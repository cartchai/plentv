///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  $meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		$meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	@override final TranslationMetadata<AppLocale, Translations> $meta;

	/// Access flat map
	dynamic operator[](String key) => $meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$app$en app = Translations$app$en.internal(_root);
	late final Translations$appIcon$en appIcon = Translations$appIcon$en.internal(_root);
	late final Translations$auth$en auth = Translations$auth$en.internal(_root);
	late final Translations$common$en common = Translations$common$en.internal(_root);
	late final Translations$screens$en screens = Translations$screens$en.internal(_root);
	late final Translations$update$en update = Translations$update$en.internal(_root);
	late final Translations$supporter$en supporter = Translations$supporter$en.internal(_root);
	late final Translations$settings$en settings = Translations$settings$en.internal(_root);
	late final Translations$themeEditor$en themeEditor = Translations$themeEditor$en.internal(_root);
	late final Translations$search$en search = Translations$search$en.internal(_root);
	late final Translations$hotkeys$en hotkeys = Translations$hotkeys$en.internal(_root);
	late final Translations$fileInfo$en fileInfo = Translations$fileInfo$en.internal(_root);
	late final Translations$mediaMenu$en mediaMenu = Translations$mediaMenu$en.internal(_root);
	late final Translations$rateSheet$en rateSheet = Translations$rateSheet$en.internal(_root);
	late final Translations$accessibility$en accessibility = Translations$accessibility$en.internal(_root);
	late final Translations$tooltips$en tooltips = Translations$tooltips$en.internal(_root);
	late final Translations$audioTracks$en audioTracks = Translations$audioTracks$en.internal(_root);
	late final Translations$videoControls$en videoControls = Translations$videoControls$en.internal(_root);
	late final Translations$stereo3d$en stereo3d = Translations$stereo3d$en.internal(_root);
	late final Translations$messages$en messages = Translations$messages$en.internal(_root);
	late final Translations$subtitlingStyling$en subtitlingStyling = Translations$subtitlingStyling$en.internal(_root);
	late final Translations$mpvConfig$en mpvConfig = Translations$mpvConfig$en.internal(_root);
	late final Translations$dialog$en dialog = Translations$dialog$en.internal(_root);
	late final Translations$profiles$en profiles = Translations$profiles$en.internal(_root);
	late final Translations$connections$en connections = Translations$connections$en.internal(_root);
	late final Translations$accountPreferences$en accountPreferences = Translations$accountPreferences$en.internal(_root);
	late final Translations$discover$en discover = Translations$discover$en.internal(_root);
	late final Translations$emergencyDebugLogSaver$en emergencyDebugLogSaver = Translations$emergencyDebugLogSaver$en.internal(_root);
	late final Translations$errors$en errors = Translations$errors$en.internal(_root);
	late final Translations$libraries$en libraries = Translations$libraries$en.internal(_root);
	late final Translations$about$en about = Translations$about$en.internal(_root);
	late final Translations$serverSelection$en serverSelection = Translations$serverSelection$en.internal(_root);
	late final Translations$hubDetail$en hubDetail = Translations$hubDetail$en.internal(_root);
	late final Translations$logs$en logs = Translations$logs$en.internal(_root);
	late final Translations$startup$en startup = Translations$startup$en.internal(_root);
	late final Translations$licenses$en licenses = Translations$licenses$en.internal(_root);
	late final Translations$navigation$en navigation = Translations$navigation$en.internal(_root);
	late final Translations$explore$en explore = Translations$explore$en.internal(_root);
	late final Translations$liveTv$en liveTv = Translations$liveTv$en.internal(_root);
	late final Translations$collections$en collections = Translations$collections$en.internal(_root);
	late final Translations$playlists$en playlists = Translations$playlists$en.internal(_root);
	late final Translations$music$en music = Translations$music$en.internal(_root);
	late final Translations$watchTogether$en watchTogether = Translations$watchTogether$en.internal(_root);
	late final Translations$downloads$en downloads = Translations$downloads$en.internal(_root);
	late final Translations$shaders$en shaders = Translations$shaders$en.internal(_root);
	late final Translations$companionRemote$en companionRemote = Translations$companionRemote$en.internal(_root);
	late final Translations$videoSettings$en videoSettings = Translations$videoSettings$en.internal(_root);
	late final Translations$performanceOverlay$en performanceOverlay = Translations$performanceOverlay$en.internal(_root);
	late final Translations$externalPlayer$en externalPlayer = Translations$externalPlayer$en.internal(_root);
	late final Translations$metadataEdit$en metadataEdit = Translations$metadataEdit$en.internal(_root);
	late final Translations$matchScreen$en matchScreen = Translations$matchScreen$en.internal(_root);
	late final Translations$serverTasks$en serverTasks = Translations$serverTasks$en.internal(_root);
	late final Translations$seerr$en seerr = Translations$seerr$en.internal(_root);
	late final Translations$services$en services = Translations$services$en.internal(_root);
	late final Translations$addServer$en addServer = Translations$addServer$en.internal(_root);
	late final Translations$deepLinks$en deepLinks = Translations$deepLinks$en.internal(_root);
	late final Translations$iptv$en iptv = Translations$iptv$en.internal(_root);
	late final Translations$iptvCategories$en iptvCategories = Translations$iptvCategories$en.internal(_root);
}

// Path: app
class Translations$app$en {
	Translations$app$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'PlenTV'
	String get title => 'PlenTV';
}

// Path: appIcon
class Translations$appIcon$en {
	Translations$appIcon$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'App icon'
	String get title => 'App icon';

	/// en: 'Default'
	String get defaultIcon => 'Default';

	/// en: 'Current icon'
	String get current => 'Current icon';

	/// en: 'Supporter perk'
	String get locked => 'Supporter perk';

	/// en: 'Alternate icons are a Supporter perk.'
	String get lockedHint => 'Alternate icons are a Supporter perk.';

	/// en: 'Couldn't change the app icon'
	String get changeFailed => 'Couldn\'t change the app icon';

	/// en: 'The new icon appears on your home screen once you leave PlenTV.'
	String get launcherHint => 'The new icon appears on your home screen once you leave PlenTV.';

	/// en: 'The new banner appears once you leave PlenTV. Android TV can keep showing the old one until the TV restarts.'
	String get tvLauncherHint => 'The new banner appears once you leave PlenTV. Android TV can keep showing the old one until the TV restarts.';

	late final Translations$appIcon$names$en names = Translations$appIcon$names$en.internal(_root);
}

// Path: auth
class Translations$auth$en {
	Translations$auth$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Sign in with Plex'
	String get signInWithPlex => 'Sign in with Plex';

	/// en: 'Show QR Code'
	String get showQRCode => 'Show QR Code';

	/// en: 'Authenticate'
	String get authenticate => 'Authenticate';

	/// en: 'Authentication timed out. Please try again.'
	String get authenticationTimeout => 'Authentication timed out. Please try again.';

	/// en: 'Scan this QR code to sign in'
	String get scanQRToSignIn => 'Scan this QR code to sign in';

	/// en: 'Waiting for authentication... Sign in from your browser.'
	String get waitingForAuth => 'Waiting for authentication...\nSign in from your browser.';

	/// en: 'Use browser'
	String get useBrowser => 'Use browser';

	/// en: 'or'
	String get or => 'or';

	/// en: 'Connect to ${product}'
	String connectToMediaBrowser({required Object product}) => 'Connect to ${product}';

	/// en: 'Quick Connect'
	String get quickConnect => 'Quick Connect';

	/// en: 'Use Quick Connect'
	String get useQuickConnect => 'Use Quick Connect';

	/// en: 'Open Quick Connect in Jellyfin and enter this code.'
	String get quickConnectInstructions => 'Open Quick Connect in Jellyfin and enter this code.';

	/// en: 'Waiting for approval…'
	String get quickConnectWaiting => 'Waiting for approval…';

	/// en: 'Cancel'
	String get quickConnectCancel => 'Cancel';

	/// en: 'Quick Connect expired. Try again.'
	String get quickConnectExpired => 'Quick Connect expired. Try again.';

	/// en: 'PlenTV could not safely recover local sign-in and pending playback data. Please sign in again.'
	String get localDataRecoveryRequired => 'PlenTV could not safely recover local sign-in and pending playback data. Please sign in again.';

	/// en: 'The Plex PIN check was rejected'
	String get pinCheckRejected => 'The Plex PIN check was rejected';
}

// Path: common
class Translations$common$en {
	Translations$common$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Cancel'
	String get cancel => 'Cancel';

	/// en: 'Save'
	String get save => 'Save';

	/// en: 'Close'
	String get close => 'Close';

	/// en: 'Clear'
	String get clear => 'Clear';

	/// en: 'Reset'
	String get reset => 'Reset';

	/// en: 'Later'
	String get later => 'Later';

	/// en: 'Submit'
	String get submit => 'Submit';

	/// en: 'Confirm'
	String get confirm => 'Confirm';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Undo'
	String get undo => 'Undo';

	/// en: 'Log out'
	String get logout => 'Log out';

	/// en: 'Unknown'
	String get unknown => 'Unknown';

	/// en: 'Refresh'
	String get refresh => 'Refresh';

	/// en: 'Yes'
	String get yes => 'Yes';

	/// en: 'No'
	String get no => 'No';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Edit'
	String get edit => 'Edit';

	/// en: 'Shuffle'
	String get shuffle => 'Shuffle';

	/// en: 'Add to...'
	String get addTo => 'Add to...';

	/// en: 'Create new'
	String get createNew => 'Create new';

	/// en: 'Connect'
	String get connect => 'Connect';

	/// en: 'Disconnect'
	String get disconnect => 'Disconnect';

	/// en: 'Play'
	String get play => 'Play';

	/// en: 'Pause'
	String get pause => 'Pause';

	/// en: 'Resume'
	String get resume => 'Resume';

	/// en: 'Error'
	String get error => 'Error';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'Home'
	String get home => 'Home';

	/// en: 'Back'
	String get back => 'Back';

	/// en: 'Settings'
	String get settings => 'Settings';

	/// en: 'Mute'
	String get mute => 'Mute';

	/// en: 'OK'
	String get ok => 'OK';

	/// en: 'Off'
	String get off => 'Off';

	/// en: 'Options'
	String get options => 'Options';

	/// en: 'Season ${number}'
	String seasonNumber({required Object number}) => 'Season ${number}';

	/// en: 'Episode ${number} - ${title}'
	String episodeNumberTitle({required Object number, required Object title}) => 'Episode ${number} - ${title}';

	/// en: 'Chapter ${number}'
	String chapterNumber({required Object number}) => 'Chapter ${number}';

	/// en: 'Reconnect'
	String get reconnect => 'Reconnect';

	/// en: 'View All'
	String get viewAll => 'View All';

	/// en: 'Checking network...'
	String get checkingNetwork => 'Checking network...';

	/// en: 'Loading servers...'
	String get loadingServers => 'Loading servers...';

	/// en: 'Connecting to servers...'
	String get connectingToServers => 'Connecting to servers...';

	/// en: 'Starting offline mode...'
	String get startingOfflineMode => 'Starting offline mode...';

	/// en: 'Loading...'
	String get loading => 'Loading...';

	/// en: 'Fullscreen'
	String get fullscreen => 'Fullscreen';

	/// en: 'Exit fullscreen'
	String get exitFullscreen => 'Exit fullscreen';

	/// en: 'Press back again to exit'
	String get pressBackAgainToExit => 'Press back again to exit';

	late final Translations$common$ratingSource$en ratingSource = Translations$common$ratingSource$en.internal(_root);

	/// en: 'N/A'
	String get notAvailable => 'N/A';

	/// en: 'URL'
	String get url => 'URL';

	/// en: 'ABC'
	String get letterKeys => 'ABC';

	late final Translations$common$mediaKind$en mediaKind = Translations$common$mediaKind$en.internal(_root);
}

// Path: screens
class Translations$screens$en {
	Translations$screens$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Licenses'
	String get licenses => 'Licenses';

	/// en: 'Switch Profile'
	String get switchProfile => 'Switch Profile';

	/// en: 'Subtitle Styling'
	String get subtitleStyling => 'Subtitle Styling';

	/// en: 'mpv.conf'
	String get mpvConfig => 'mpv.conf';

	/// en: 'Logs'
	String get logs => 'Logs';
}

// Path: update
class Translations$update$en {
	Translations$update$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Update Available'
	String get available => 'Update Available';

	/// en: 'Version ${version} is available'
	String versionAvailable({required Object version}) => 'Version ${version} is available';

	/// en: 'Current: ${version}'
	String currentVersion({required Object version}) => 'Current: ${version}';

	/// en: 'Skip This Version'
	String get skipVersion => 'Skip This Version';

	/// en: 'View Release'
	String get viewRelease => 'View Release';

	/// en: 'You are on the latest version'
	String get latestVersion => 'You are on the latest version';

	/// en: 'Failed to check for updates'
	String get checkFailed => 'Failed to check for updates';

	/// en: 'Download APK'
	String get downloadApk => 'Download APK';

	/// en: 'Download'
	String get download => 'Download';

	/// en: 'Downloading update…'
	String get downloading => 'Downloading update…';

	/// en: '${downloaded} of ${total}'
	String downloadProgress({required Object downloaded, required Object total}) => '${downloaded} of ${total}';

	/// en: 'Download complete'
	String get downloadComplete => 'Download complete';

	/// en: 'Install'
	String get install => 'Install';

	/// en: 'Installing…'
	String get installing => 'Installing…';

	/// en: 'Closing cancels the download — progress is kept.'
	String get downloadCloseHint => 'Closing cancels the download — progress is kept.';

	/// en: 'Couldn't open the release page on this device.'
	String get releasePageUnavailable => 'Couldn\'t open the release page on this device.';

	/// en: 'PlenTV downloads the APK itself. When it finishes, tap Install — it installs over the current PlenTV.'
	String get inAppDownloadHint => 'PlenTV downloads the APK itself. When it finishes, tap Install — it installs over the current PlenTV.';

	/// en: 'Installs over the current PlenTV. You may be asked to allow “Install unknown apps” for PlenTV first.'
	String get installUpdateHint => 'Installs over the current PlenTV. You may be asked to allow “Install unknown apps” for PlenTV first.';

	/// en: 'The download failed. Check your connection and try again.'
	String get downloadFailed => 'The download failed. Check your connection and try again.';

	/// en: 'Download cancelled — progress kept. Tap Download to resume.'
	String get downloadCancelled => 'Download cancelled — progress kept. Tap Download to resume.';

	/// en: 'This device couldn't open the installer. Open the release page to download the APK instead.'
	String get installUnavailable => 'This device couldn\'t open the installer. Open the release page to download the APK instead.';

	/// en: 'This release has no APK attached yet — open the release page for details.'
	String get noApkAttached => 'This release has no APK attached yet — open the release page for details.';

	/// en: 'This update has no build for this device — open the release page to get the right one.'
	String get noApkForDevice => 'This update has no build for this device — open the release page to get the right one.';

	/// en: 'Your browser will download the APK. Open the download, and allow “Install unknown apps” for your browser if asked — it installs over the current PlenTV.'
	String get installApkHint => 'Your browser will download the APK. Open the download, and allow “Install unknown apps” for your browser if asked — it installs over the current PlenTV.';

	/// en: 'What’s new'
	String get releaseNotes => 'What’s new';
}

// Path: supporter
class Translations$supporter$en {
	Translations$supporter$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'PlenTV Supporter'
	String get title => 'PlenTV Supporter';

	/// en: 'A one-time purchase that supports PlenTV's development and unlocks cosmetic extras:'
	String get intro => 'A one-time purchase that supports PlenTV\'s development and unlocks cosmetic extras:';

	/// en: 'Preset themes'
	String get presetThemes => 'Preset themes';

	/// en: 'Ember, Glacier, Forest, Plum and Paper'
	String get presetThemesDescription => 'Ember, Glacier, Forest, Plum and Paper';

	/// en: 'Custom theme'
	String get customTheme => 'Custom theme';

	/// en: 'Pick every color yourself'
	String get customThemeDescription => 'Pick every color yourself';

	/// en: 'App icons'
	String get appIcons => 'App icons';

	/// en: 'Choose an alternate PlenTV icon'
	String get appIconsDescription => 'Choose an alternate PlenTV icon';

	/// en: 'Buy for ${price}'
	String buy({required Object price}) => 'Buy for ${price}';

	/// en: 'Loading price...'
	String get loadingPrice => 'Loading price...';

	/// en: 'Restore Purchases'
	String get restore => 'Restore Purchases';

	/// en: 'Your purchase is waiting for payment or approval. The extras unlock as soon as the store completes it.'
	String get pending => 'Your purchase is waiting for payment or approval. The extras unlock as soon as the store completes it.';

	/// en: 'Thank you for supporting PlenTV'
	String get thankYouTitle => 'Thank you for supporting PlenTV';

	/// en: 'Your Supporter extras are unlocked.'
	String get thankYouBody => 'Your Supporter extras are unlocked.';

	/// en: 'Unlock themes and app icons with a one-time purchase'
	String get tileSubtitle => 'Unlock themes and app icons with a one-time purchase';

	/// en: 'Unlock themes with a one-time purchase'
	String get tileSubtitleThemesOnly => 'Unlock themes with a one-time purchase';

	/// en: 'Thank you for your support'
	String get tileUnlocked => 'Thank you for your support';

	late final Translations$supporter$errors$en errors = Translations$supporter$errors$en.internal(_root);
}

// Path: settings
class Translations$settings$en {
	Translations$settings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Settings'
	String get title => 'Settings';

	/// en: 'Language'
	String get language => 'Language';

	/// en: 'Theme'
	String get theme => 'Theme';

	/// en: 'Appearance'
	String get appearance => 'Appearance';

	/// en: 'Video Playback'
	String get videoPlayback => 'Video Playback';

	/// en: 'Configure playback behavior'
	String get videoPlaybackDescription => 'Configure playback behavior';

	/// en: 'Advanced'
	String get advanced => 'Advanced';

	/// en: 'Episode Poster Style'
	String get episodePosterMode => 'Episode Poster Style';

	/// en: 'Series Poster'
	String get seriesPoster => 'Series Poster';

	/// en: 'Season Poster'
	String get seasonPoster => 'Season Poster';

	/// en: 'Thumbnail'
	String get episodeThumbnail => 'Thumbnail';

	/// en: 'Display featured content carousel on home screen'
	String get showHeroSectionDescription => 'Display featured content carousel on home screen';

	/// en: 'Super Spoof'
	String get superSpoof => 'Super Spoof';

	/// en: 'Make provider requests look like a generic player, to work around Wi-Fi networks that block the app. Off by default — turn it on only if your provider keeps refusing the app.'
	String get superSpoofDescription => 'Make provider requests look like a generic player, to work around Wi-Fi networks that block the app. Off by default — turn it on only if your provider keeps refusing the app.';

	/// en: 'Super Spoof User-Agent'
	String get superSpoofUserAgent => 'Super Spoof User-Agent';

	/// en: 'Off — use the normal User-Agent'
	String get superSpoofUserAgentOff => 'Off — use the normal User-Agent';

	/// en: 'Spoof request headers'
	String get superSpoofHeaders => 'Spoof request headers';

	/// en: 'Send generic-player request headers along with the disguised User-Agent.'
	String get superSpoofHeadersDescription => 'Send generic-player request headers along with the disguised User-Agent.';

	/// en: 'Spoof streams and artwork too'
	String get superSpoofStreams => 'Spoof streams and artwork too';

	/// en: 'Use the same disguise for video streams and poster art, not just catalog and guide requests.'
	String get superSpoofStreamsDescription => 'Use the same disguise for video streams and poster art, not just catalog and guide requests.';

	/// en: 'Spoof transport'
	String get superSpoofTransport => 'Spoof transport';

	/// en: 'Dart (the app's own)'
	String get superSpoofTransportDart => 'Dart (the app\'s own)';

	/// en: 'IPv4-only'
	String get superSpoofTransportIpv4 => 'IPv4-only';

	/// en: 'Chrome (Cronet)'
	String get superSpoofTransportCronet => 'Chrome (Cronet)';

	/// en: 'Platform (Android)'
	String get superSpoofTransportPlatform => 'Platform (Android)';

	/// en: 'Request live TV as MPEG-TS'
	String get iptvLiveTs => 'Request live TV as MPEG-TS';

	/// en: 'Live channels come as .ts streams like other TV apps instead of HLS playlists. Off by default; try it if live TV still gets refused on your Wi-Fi.'
	String get iptvLiveTsDescription => 'Live channels come as .ts streams like other TV apps instead of HLS playlists. Off by default; try it if live TV still gets refused on your Wi-Fi.';

	/// en: 'Prefer IPv4'
	String get preferIpv4 => 'Prefer IPv4';

	/// en: 'Provider requests connect over IPv4 only, like the Fire Stick, instead of the phone's IPv6 connection. Off by default; try it if your provider still refuses the app on your Wi-Fi. When it's on, it wins over the Super Spoof transport choice.'
	String get preferIpv4Description => 'Provider requests connect over IPv4 only, like the Fire Stick, instead of the phone\'s IPv6 connection. Off by default; try it if your provider still refuses the app on your Wi-Fi. When it\'s on, it wins over the Super Spoof transport choice.';

	/// en: 'VPN (WARP)'
	String get warpVpn => 'VPN (WARP)';

	/// en: 'Route the app's own provider requests through Cloudflare's free WARP network, so they come from a different address. Only the app's provider traffic goes through it — nothing else on the phone. Off by default.'
	String get warpVpnDescription => 'Route the app\'s own provider requests through Cloudflare\'s free WARP network, so they come from a different address. Only the app\'s provider traffic goes through it — nothing else on the phone. Off by default.';

	/// en: 'Starting…'
	String get warpVpnStateStarting => 'Starting…';

	/// en: 'On — provider traffic goes through WARP'
	String get warpVpnStateOn => 'On — provider traffic goes through WARP';

	/// en: 'Failed to start — provider requests are going out directly'
	String get warpVpnStateFailed => 'Failed to start — provider requests are going out directly';

	/// en: 'Cloudflare WARP terms'
	String get warpTermsTitle => 'Cloudflare WARP terms';

	/// en: 'Turning this on signs the app up for a free WARP account with Cloudflare, and routes the app's own provider requests through Cloudflare's WARP network. Your provider requests will come from a Cloudflare address instead of your home address, and Cloudflare will see that traffic pass through its network. Only the app's provider traffic goes through it — nothing else on the phone. Cloudflare's WARP terms and privacy policy apply; you can read them in full before you decide.'
	String get warpTermsBody => 'Turning this on signs the app up for a free WARP account with Cloudflare, and routes the app\'s own provider requests through Cloudflare\'s WARP network. Your provider requests will come from a Cloudflare address instead of your home address, and Cloudflare will see that traffic pass through its network. Only the app\'s provider traffic goes through it — nothing else on the phone. Cloudflare\'s WARP terms and privacy policy apply; you can read them in full before you decide.';

	/// en: 'Read Cloudflare's WARP terms'
	String get warpTermsReadTerms => 'Read Cloudflare\'s WARP terms';

	/// en: 'Read Cloudflare's privacy policy'
	String get warpTermsReadPrivacy => 'Read Cloudflare\'s privacy policy';

	/// en: 'I accept'
	String get warpTermsAccept => 'I accept';

	/// en: 'Not now'
	String get warpTermsDecline => 'Not now';

	/// en: 'The VPN stays off until you accept Cloudflare's terms.'
	String get warpTermsRequired => 'The VPN stays off until you accept Cloudflare\'s terms.';

	/// en: 'Tunnel transport'
	String get warpTransport => 'Tunnel transport';

	/// en: 'MASQUE (port 443)'
	String get warpTransportMasque => 'MASQUE (port 443)';

	/// en: 'WireGuard (UDP 2408)'
	String get warpTransportWireguard => 'WireGuard (UDP 2408)';

	/// en: 'MASQUE transport'
	String get warpMasqueVhttp => 'MASQUE transport';

	/// en: 'Auto (H3, fall back to H2)'
	String get warpMasqueVhttpAuto => 'Auto (H3, fall back to H2)';

	/// en: 'H3 (QUIC)'
	String get warpMasqueVhttpH3 => 'H3 (QUIC)';

	/// en: 'H2 (TCP 443)'
	String get warpMasqueVhttpH2 => 'H2 (TCP 443)';

	/// en: 'Reset WARP registration'
	String get resetWarpRegistration => 'Reset WARP registration';

	/// en: 'Sign up for a fresh free WARP account, replacing the current one. Only use this if the tunnel still won't connect — a fresh sign-up gets a new account, a new ID and new keys. If it fails, the current account stays put.'
	String get resetWarpRegistrationDescription => 'Sign up for a fresh free WARP account, replacing the current one. Only use this if the tunnel still won\'t connect — a fresh sign-up gets a new account, a new ID and new keys. If it fails, the current account stays put.';

	/// en: 'WARP registration reset — turn the VPN on to use the fresh account.'
	String get resetWarpRegistrationSuccess => 'WARP registration reset — turn the VPN on to use the fresh account.';

	/// en: 'Cloudflare said too many sign-ups — wait a minute and try again.'
	String get resetWarpRegistrationRateLimited => 'Cloudflare said too many sign-ups — wait a minute and try again.';

	/// en: 'The fresh sign-up failed — the current account is still there.'
	String get resetWarpRegistrationFailed => 'The fresh sign-up failed — the current account is still there.';

	/// en: 'Seconds'
	String get secondsLabel => 'Seconds';

	/// en: 'Minutes'
	String get minutesLabel => 'Minutes';

	/// en: 's'
	String get secondsShort => 's';

	/// en: 'm'
	String get minutesShort => 'm';

	/// en: 'Enter duration (${min}-${max})'
	String durationHint({required Object min, required Object max}) => 'Enter duration (${min}-${max})';

	/// en: 'System'
	String get systemTheme => 'System';

	/// en: 'Light'
	String get lightTheme => 'Light';

	/// en: 'Dark'
	String get darkTheme => 'Dark';

	/// en: 'OLED'
	String get oledTheme => 'OLED';

	/// en: 'Ember'
	String get emberTheme => 'Ember';

	/// en: 'Glacier'
	String get glacierTheme => 'Glacier';

	/// en: 'Forest'
	String get forestTheme => 'Forest';

	/// en: 'Plum'
	String get plumTheme => 'Plum';

	/// en: 'Paper'
	String get paperTheme => 'Paper';

	/// en: 'Library Density'
	String get libraryDensity => 'Library Density';

	/// en: 'Display Scale'
	String get displayScale => 'Display Scale';

	/// en: 'Compact'
	String get compact => 'Compact';

	/// en: 'Comfortable'
	String get comfortable => 'Comfortable';

	/// en: 'Grid Spacing'
	String get gridSpacing => 'Grid Spacing';

	/// en: 'Tight'
	String get gridSpacingTight => 'Tight';

	/// en: 'Normal'
	String get gridSpacingNormal => 'Normal';

	/// en: 'Spacious'
	String get gridSpacingSpacious => 'Spacious';

	/// en: 'Corner Spotlight Backdrop'
	String get tvCornerSpotlightBackdrop => 'Corner Spotlight Backdrop';

	/// en: 'Show spotlight artwork in the top-right corner instead of filling the screen'
	String get tvCornerSpotlightBackdropDescription => 'Show spotlight artwork in the top-right corner instead of filling the screen';

	/// en: 'View Mode'
	String get viewMode => 'View Mode';

	/// en: 'Grid'
	String get gridView => 'Grid';

	/// en: 'List'
	String get listView => 'List';

	/// en: 'Show Hero Section'
	String get showHeroSection => 'Show Hero Section';

	/// en: 'Continue Watching Action'
	String get continueWatchingAction => 'Continue Watching Action';

	/// en: 'Play'
	String get continueWatchingPlay => 'Play';

	/// en: 'Open Details'
	String get continueWatchingDetails => 'Open Details';

	/// en: 'Episode Action'
	String get episodeAction => 'Episode Action';

	/// en: 'Play'
	String get episodePlay => 'Play';

	/// en: 'Open Details'
	String get episodeDetails => 'Open Details';

	/// en: 'Use Home Layout'
	String get useGlobalHubs => 'Use Home Layout';

	/// en: 'Show unified home hubs. Otherwise use library recommendations.'
	String get useGlobalHubsDescription => 'Show unified home hubs. Otherwise use library recommendations.';

	/// en: 'Show Server Name on Hubs'
	String get showServerNameOnHubs => 'Show Server Name on Hubs';

	/// en: 'Always show server names in hub titles.'
	String get showServerNameOnHubsDescription => 'Always show server names in hub titles.';

	/// en: 'Group Libraries by Server'
	String get groupLibrariesByServer => 'Group Libraries by Server';

	/// en: 'Group sidebar libraries under each media server.'
	String get groupLibrariesByServerDescription => 'Group sidebar libraries under each media server.';

	/// en: 'Always Keep Sidebar Open'
	String get alwaysKeepSidebarOpen => 'Always Keep Sidebar Open';

	/// en: 'Sidebar stays expanded and content area adjusts to fit'
	String get alwaysKeepSidebarOpenDescription => 'Sidebar stays expanded and content area adjusts to fit';

	/// en: 'Show Unwatched Count'
	String get showUnwatchedCount => 'Show Unwatched Count';

	/// en: 'Display unwatched episode count on shows and seasons'
	String get showUnwatchedCountDescription => 'Display unwatched episode count on shows and seasons';

	/// en: 'Show Watched Indicators'
	String get showWatchedIndicators => 'Show Watched Indicators';

	/// en: 'Display a checkmark on watched movies, shows, and episodes'
	String get showWatchedIndicatorsDescription => 'Display a checkmark on watched movies, shows, and episodes';

	/// en: 'Show Episode Number on Cards'
	String get showEpisodeNumberOnCards => 'Show Episode Number on Cards';

	/// en: 'Show season and episode number on episode cards'
	String get showEpisodeNumberOnCardsDescription => 'Show season and episode number on episode cards';

	/// en: 'Show Season Posters on Tabs'
	String get showSeasonPostersOnTabs => 'Show Season Posters on Tabs';

	/// en: 'Show each season's poster above its tab'
	String get showSeasonPostersOnTabsDescription => 'Show each season\'s poster above its tab';

	/// en: 'Full TV Cards'
	String get tvFullCardLayout => 'Full TV Cards';

	/// en: 'Use image-only TV cards with actor names overlaid'
	String get tvFullCardLayoutDescription => 'Use image-only TV cards with actor names overlaid';

	/// en: 'Focus Glow'
	String get focusGlow => 'Focus Glow';

	/// en: 'Draw a soft glow around the focused card'
	String get focusGlowDescription => 'Draw a soft glow around the focused card';

	/// en: 'Visual Effects'
	String get visualEffects => 'Visual Effects';

	/// en: 'Auto'
	String get visualEffectsAuto => 'Auto';

	/// en: 'Reduce effects automatically on low-power devices'
	String get visualEffectsAutoDescription => 'Reduce effects automatically on low-power devices';

	/// en: 'Full'
	String get visualEffectsFull => 'Full';

	/// en: 'Reduced'
	String get visualEffectsReduced => 'Reduced';

	/// en: 'Fewer animations and lower-resolution artwork'
	String get visualEffectsReducedDescription => 'Fewer animations and lower-resolution artwork';

	/// en: 'Hide Spoilers for Unwatched Episodes'
	String get hideSpoilers => 'Hide Spoilers for Unwatched Episodes';

	/// en: 'Blur thumbnails and descriptions for unwatched episodes'
	String get hideSpoilersDescription => 'Blur thumbnails and descriptions for unwatched episodes';

	/// en: 'Player Backend'
	String get playerBackend => 'Player Backend';

	/// en: 'ExoPlayer'
	String get exoPlayer => 'ExoPlayer';

	/// en: 'mpv'
	String get mpv => 'mpv';

	/// en: 'Hardware Decoding'
	String get hardwareDecoding => 'Hardware Decoding';

	/// en: 'Use hardware acceleration when available'
	String get hardwareDecodingDescription => 'Use hardware acceleration when available';

	/// en: 'Live low-latency zapping'
	String get liveLowLatencyZapping => 'Live low-latency zapping';

	/// en: 'Switch live channels faster by buffering less before playback starts. May stutter on slow or unstable Wi-Fi.'
	String get liveLowLatencyZappingDescription => 'Switch live channels faster by buffering less before playback starts. May stutter on slow or unstable Wi-Fi.';

	/// en: 'Clear saved decoder choices'
	String get clearDecoderMemo => 'Clear saved decoder choices';

	/// en: 'Forget which live channels start on the software video output instead of the hardware plane'
	String get clearDecoderMemoDescription => 'Forget which live channels start on the software video output instead of the hardware plane';

	/// en: 'Saved decoder choices cleared'
	String get clearDecoderMemoDone => 'Saved decoder choices cleared';

	/// en: 'Playback Buffer'
	String get playbackBuffer => 'Playback Buffer';

	/// en: 'Auto (Recommended)'
	String get playbackBufferAuto => 'Auto (Recommended)';

	/// en: 'Large'
	String get playbackBufferLarge => 'Large';

	/// en: 'Extra Large'
	String get playbackBufferExtraLarge => 'Extra Large';

	/// en: 'Buffer more against unstable connections. Also limited by Buffer Size.'
	String get playbackBufferDescription => 'Buffer more against unstable connections. Also limited by Buffer Size.';

	/// en: 'Default Quality'
	String get defaultQualityTitle => 'Default Quality';

	/// en: 'Default Quality on Cellular'
	String get cellularQualityTitle => 'Default Quality on Cellular';

	/// en: 'Same as Default Quality'
	String get cellularQualitySameAsDefault => 'Same as Default Quality';

	/// en: 'Play Smaller Videos at Original Quality'
	String get directPlayCoveredQuality => 'Play Smaller Videos at Original Quality';

	/// en: 'Direct play videos already within the quality limit instead of transcoding them'
	String get directPlayCoveredQualityDescription => 'Direct play videos already within the quality limit instead of transcoding them';

	/// en: 'Video Codecs'
	String get videoCodecs => 'Video Codecs';

	/// en: 'Unchecked codecs are transcoded by the server'
	String get videoCodecsDescription => 'Unchecked codecs are transcoded by the server';

	/// en: 'Always accepted'
	String get videoCodecsAlwaysAccepted => 'Always accepted';

	/// en: 'Music Quality'
	String get musicQualityTitle => 'Music Quality';

	/// en: 'Subtitle Styling'
	String get subtitleStyling => 'Subtitle Styling';

	/// en: 'Customize subtitle appearance'
	String get subtitleStylingDescription => 'Customize subtitle appearance';

	/// en: 'Small Skip Duration'
	String get smallSkipDuration => 'Small Skip Duration';

	/// en: 'Large Skip Duration'
	String get largeSkipDuration => 'Large Skip Duration';

	/// en: 'Rewind on Resume'
	String get rewindOnResume => 'Rewind on Resume';

	/// en: '${seconds} seconds'
	String secondsUnit({required Object seconds}) => '${seconds} seconds';

	/// en: 'Default Sleep Timer'
	String get defaultSleepTimer => 'Default Sleep Timer';

	/// en: '${minutes} minutes'
	String minutesUnit({required Object minutes}) => '${minutes} minutes';

	/// en: 'Remember track selections per show/movie'
	String get rememberTrackSelections => 'Remember track selections per show/movie';

	/// en: 'Remember audio and subtitle choices per title'
	String get rememberTrackSelectionsDescription => 'Remember audio and subtitle choices per title';

	/// en: 'Plex saves each choice on the server per file; Jellyfin also turns on the account's Remember selections; Emby is not supported'
	String get rememberTrackSelectionsBackendRule => 'Plex saves each choice on the server per file; Jellyfin also turns on the account\'s Remember selections; Emby is not supported';

	/// en: 'Use server's per-episode track selections'
	String get followServerTrackSelections => 'Use server\'s per-episode track selections';

	/// en: 'On episode change, apply the audio and subtitles selected on the server instead of carrying over the current choice'
	String get followServerTrackSelectionsDescription => 'On episode change, apply the audio and subtitles selected on the server instead of carrying over the current choice';

	/// en: 'Remember music session'
	String get resumeMusicOnLaunch => 'Remember music session';

	/// en: 'Reopen the last song paused where it left off when the app starts'
	String get resumeMusicOnLaunchDescription => 'Reopen the last song paused where it left off when the app starts';

	/// en: 'Show chapter markers on seek bar'
	String get showChapterMarkersOnTimeline => 'Show chapter markers on seek bar';

	/// en: 'Segment the seek bar at chapter boundaries'
	String get showChapterMarkersOnTimelineDescription => 'Segment the seek bar at chapter boundaries';

	/// en: 'Specials in episode order'
	String get specialsOrdering => 'Specials in episode order';

	/// en: 'Where specials play in a show's watch order'
	String get specialsOrderingDescription => 'Where specials play in a show\'s watch order';

	/// en: 'Follow server order'
	String get specialsOrderingServer => 'Follow server order';

	/// en: 'Interleave by air date'
	String get specialsOrderingAirDate => 'Interleave by air date';

	/// en: 'After regular seasons'
	String get specialsOrderingLast => 'After regular seasons';

	/// en: 'Click on video to toggle play/pause'
	String get clickVideoTogglesPlayback => 'Click on video to toggle play/pause';

	/// en: 'Click video to play/pause instead of showing controls.'
	String get clickVideoTogglesPlaybackDescription => 'Click video to play/pause instead of showing controls.';

	/// en: 'Video Player Controls'
	String get videoPlayerControls => 'Video Player Controls';

	/// en: 'Keyboard Shortcuts'
	String get keyboardShortcuts => 'Keyboard Shortcuts';

	/// en: 'Customize keyboard shortcuts'
	String get keyboardShortcutsDescription => 'Customize keyboard shortcuts';

	/// en: 'Video Player Navigation'
	String get videoPlayerNavigation => 'Video Player Navigation';

	/// en: 'Use arrow keys to navigate video player controls'
	String get videoPlayerNavigationDescription => 'Use arrow keys to navigate video player controls';

	/// en: 'Watch Together Relay'
	String get watchTogetherRelay => 'Watch Together Relay';

	/// en: 'Public Open Watch Party relays unless you set your own'
	String get watchTogetherRelayDescription => 'Public Open Watch Party relays unless you set your own';

	/// en: 'https://my-relay.example.com'
	String get watchTogetherRelayHint => 'https://my-relay.example.com';

	/// en: 'Enter a valid HTTP or HTTPS relay base URL.'
	String get watchTogetherRelayInvalid => 'Enter a valid HTTP or HTTPS relay base URL.';

	/// en: 'Last crash'
	String get lastCrash => 'Last crash';

	/// en: 'No Dart error recorded — if the app still crashed, the crash is outside Dart code'
	String get lastCrashNone => 'No Dart error recorded — if the app still crashed, the crash is outside Dart code';

	/// en: 'The app did not shut down cleanly last time, and no Dart error was recorded — if it crashed, the crash is likely outside Dart code'
	String get lastCrashAbnormalExit => 'The app did not shut down cleanly last time, and no Dart error was recorded — if it crashed, the crash is likely outside Dart code';

	/// en: 'Checking for a recorded crash…'
	String get lastCrashLoading => 'Checking for a recorded crash…';

	/// en: 'Clear'
	String get lastCrashClear => 'Clear';

	/// en: 'Clear crash history?'
	String get lastCrashClearTitle => 'Clear crash history?';

	/// en: 'Delete all recorded crashes? This can't be undone.'
	String get lastCrashClearMessage => 'Delete all recorded crashes? This can\'t be undone.';

	/// en: 'Crash history cleared.'
	String get lastCrashCleared => 'Crash history cleared.';

	/// en: 'Clear last crash?'
	String get lastCrashClearLastTitle => 'Clear last crash?';

	/// en: 'Delete the recorded last crash? This can't be undone.'
	String get lastCrashClearLastMessage => 'Delete the recorded last crash? This can\'t be undone.';

	/// en: 'Last crash cleared.'
	String get lastCrashLastCleared => 'Last crash cleared.';

	/// en: 'Crash history'
	String get lastCrashHistory => 'Crash history';

	/// en: 'View Logs'
	String get viewLogs => 'View Logs';

	/// en: 'View application logs'
	String get viewLogsDescription => 'View application logs';

	/// en: 'Clear Image Cache'
	String get clearImageCache => 'Clear Image Cache';

	/// en: 'Clear cached artwork and thumbnails. Images may load slower until downloaded again.'
	String get clearImageCacheDescription => 'Clear cached artwork and thumbnails. Images may load slower until downloaded again.';

	/// en: 'Image cache cleared successfully'
	String get clearImageCacheSuccess => 'Image cache cleared successfully';

	/// en: 'Reset Settings'
	String get resetSettings => 'Reset Settings';

	/// en: 'Restore default settings. This can't be undone.'
	String get resetSettingsDescription => 'Restore default settings. This can\'t be undone.';

	/// en: 'Settings reset successfully'
	String get resetSettingsSuccess => 'Settings reset successfully';

	/// en: 'Backup'
	String get backup => 'Backup';

	/// en: 'Back up everything'
	String get exportForkBackup => 'Back up everything';

	/// en: 'Save all settings, connections, favourites and guide data to one file'
	String get exportForkBackupDescription => 'Save all settings, connections, favourites and guide data to one file';

	/// en: 'Keep this file private'
	String get exportForkBackupWarningTitle => 'Keep this file private';

	/// en: 'This backup file contains your logins. Keep it private — never share it, and never upload it anywhere.'
	String get exportForkBackupWarning => 'This backup file contains your logins. Keep it private — never share it, and never upload it anywhere.';

	/// en: 'Backup saved'
	String get exportForkBackupSuccess => 'Backup saved';

	/// en: 'Restore a backup'
	String get importForkBackup => 'Restore a backup';

	/// en: 'Restore everything from a backup file'
	String get importForkBackupDescription => 'Restore everything from a backup file';

	/// en: 'This will replace your current connections, settings, favourites and guide data with the backup. Continue?'
	String get importForkBackupConfirm => 'This will replace your current connections, settings, favourites and guide data with the backup. Continue?';

	/// en: 'This file isn't a valid PlenTV backup'
	String get importForkBackupInvalidFile => 'This file isn\'t a valid PlenTV backup';

	/// en: 'Backup restored'
	String get importForkBackupSummaryTitle => 'Backup restored';

	/// en: '${connections} connections · ${profiles} profiles · ${settings} settings · ${guideSettings} guide settings · ${guideStores} guide stores · ${favourites} favourites · ${resume} watch positions · ${hidden} hidden channels'
	String importForkBackupSummary({required Object connections, required Object profiles, required Object settings, required Object guideSettings, required Object guideStores, required Object favourites, required Object resume, required Object hidden}) => '${connections} connections · ${profiles} profiles · ${settings} settings · ${guideSettings} guide settings · ${guideStores} guide stores · ${favourites} favourites · ${resume} watch positions · ${hidden} hidden channels';

	/// en: '(one) {1 item could not be restored} (other) {${count} items could not be restored}'
	String importForkBackupSkipped({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 item could not be restored',
		other: '${count} items could not be restored',
	);

	/// en: 'Active profile restored'
	String get importForkBackupActiveProfile => 'Active profile restored';

	/// en: 'No active profile in the backup'
	String get importForkBackupNoActiveProfile => 'No active profile in the backup';

	/// en: 'The catalog (channels, movies and series) was not in the backup. It reloads on its own after the restore — give it a moment.'
	String get importForkBackupCatalogNote => 'The catalog (channels, movies and series) was not in the backup. It reloads on its own after the restore — give it a moment.';

	/// en: 'Open Live TV settings'
	String get importForkBackupOpenIptvSettings => 'Open Live TV settings';

	/// en: 'Shortcuts reset to defaults'
	String get shortcutsReset => 'Shortcuts reset to defaults';

	/// en: 'This will replace your custom shortcuts with the defaults. Continue?'
	String get resetShortcutsConfirm => 'This will replace your custom shortcuts with the defaults. Continue?';

	/// en: 'About'
	String get about => 'About';

	/// en: 'App information and licenses'
	String get aboutDescription => 'App information and licenses';

	/// en: 'Updates'
	String get updates => 'Updates';

	/// en: 'Update Available'
	String get updateAvailable => 'Update Available';

	/// en: 'Check for Updates'
	String get checkForUpdates => 'Check for Updates';

	/// en: 'Automatically check for updates on startup'
	String get autoCheckUpdatesOnStartup => 'Automatically check for updates on startup';

	/// en: 'Notify when an update is available at launch'
	String get autoCheckUpdatesOnStartupDescription => 'Notify when an update is available at launch';

	/// en: 'View releases on GitHub'
	String get viewReleasesOnGitHub => 'View releases on GitHub';

	/// en: 'Please enter a valid number'
	String get validationErrorEnterNumber => 'Please enter a valid number';

	/// en: 'Duration must be between ${min} and ${max} ${unit}'
	String validationErrorDuration({required Object min, required Object max, required Object unit}) => 'Duration must be between ${min} and ${max} ${unit}';

	/// en: 'Shortcut already assigned to ${action}'
	String shortcutAlreadyAssigned({required Object action}) => 'Shortcut already assigned to ${action}';

	/// en: 'Shortcut updated for ${action}'
	String shortcutUpdated({required Object action}) => 'Shortcut updated for ${action}';

	/// en: 'Could not save changes. Try again.'
	String get saveFailed => 'Could not save changes. Try again.';

	/// en: 'Auto-Play & Skip'
	String get autoPlayAndSkip => 'Auto-Play & Skip';

	/// en: 'Auto-Play Next Episode'
	String get autoPlayNextEpisode => 'Auto-Play Next Episode';

	/// en: 'Start the next episode automatically when one ends'
	String get autoPlayNextEpisodeDescription => 'Start the next episode automatically when one ends';

	/// en: 'Shuffle Starts at Beginning'
	String get shuffleStartsFromBeginning => 'Shuffle Starts at Beginning';

	/// en: 'Start each episode at the beginning when shuffling instead of resuming'
	String get shuffleStartsFromBeginningDescription => 'Start each episode at the beginning when shuffling instead of resuming';

	/// en: 'Play Next Countdown'
	String get playNextCountdown => 'Play Next Countdown';

	/// en: 'Play immediately'
	String get playNextCountdownImmediate => 'Play immediately';

	/// en: 'Skip Intro'
	String get skipIntroMode => 'Skip Intro';

	/// en: 'Play intros normally without a skip button'
	String get skipIntroModeOffDescription => 'Play intros normally without a skip button';

	/// en: 'Show a skip button when an intro starts'
	String get skipIntroModeButtonDescription => 'Show a skip button when an intro starts';

	/// en: 'Skip intros automatically after the delay below'
	String get skipIntroModeAutoDescription => 'Skip intros automatically after the delay below';

	/// en: 'Skip Credits'
	String get skipCreditsMode => 'Skip Credits';

	/// en: 'Play credits normally without a skip button'
	String get skipCreditsModeOffDescription => 'Play credits normally without a skip button';

	/// en: 'Show a skip button when credits start'
	String get skipCreditsModeButtonDescription => 'Show a skip button when credits start';

	/// en: 'Skip credits automatically and play the next episode'
	String get skipCreditsModeAutoDescription => 'Skip credits automatically and play the next episode';

	/// en: 'Off'
	String get skipMarkerModeOff => 'Off';

	/// en: 'Show button'
	String get skipMarkerModeButton => 'Show button';

	/// en: 'Automatic'
	String get skipMarkerModeAuto => 'Automatic';

	/// en: 'Force Fallback Markers'
	String get forceSkipMarkerFallback => 'Force Fallback Markers';

	/// en: 'Use chapter title patterns even when Plex has markers'
	String get forceSkipMarkerFallbackDescription => 'Use chapter title patterns even when Plex has markers';

	/// en: 'Auto Skip Delay'
	String get autoSkipDelay => 'Auto Skip Delay';

	/// en: 'Wait ${seconds} seconds before auto-skipping'
	String autoSkipDelayDescription({required Object seconds}) => 'Wait ${seconds} seconds before auto-skipping';

	/// en: 'Intro Marker Pattern'
	String get introPattern => 'Intro Marker Pattern';

	/// en: 'Regex pattern to match intro markers in chapter titles'
	String get introPatternDescription => 'Regex pattern to match intro markers in chapter titles';

	/// en: 'Credits Marker Pattern'
	String get creditsPattern => 'Credits Marker Pattern';

	/// en: 'Regex pattern to match credits markers in chapter titles'
	String get creditsPatternDescription => 'Regex pattern to match credits markers in chapter titles';

	/// en: 'Invalid regular expression'
	String get invalidRegex => 'Invalid regular expression';

	/// en: 'Regular expression'
	String get regex => 'Regular expression';

	/// en: 'Downloads'
	String get downloads => 'Downloads';

	/// en: 'Choose where to store downloaded content'
	String get downloadLocationDescription => 'Choose where to store downloaded content';

	/// en: 'Default (App Storage)'
	String get downloadLocationDefault => 'Default (App Storage)';

	/// en: 'Custom Location'
	String get downloadLocationCustom => 'Custom Location';

	/// en: 'Select Folder'
	String get selectFolder => 'Select Folder';

	/// en: 'Reset to Default'
	String get resetToDefault => 'Reset to Default';

	/// en: 'Current: ${path}'
	String currentPath({required Object path}) => 'Current: ${path}';

	/// en: 'Download location changed'
	String get downloadLocationChanged => 'Download location changed';

	/// en: 'Download location reset to default'
	String get downloadLocationReset => 'Download location reset to default';

	/// en: 'Selected folder is not writable'
	String get downloadLocationInvalid => 'Selected folder is not writable';

	/// en: 'Folder selection is not available on this device'
	String get downloadLocationPickerUnavailable => 'Folder selection is not available on this device';

	/// en: 'Download on Wi-Fi only'
	String get downloadOnWifiOnly => 'Download on Wi-Fi only';

	/// en: 'Prevent downloads when on cellular data'
	String get downloadOnWifiOnlyDescription => 'Prevent downloads when on cellular data';

	/// en: 'Auto-remove watched downloads'
	String get autoRemoveWatchedDownloads => 'Auto-remove watched downloads';

	/// en: 'Delete watched downloads automatically'
	String get autoRemoveWatchedDownloadsDescription => 'Delete watched downloads automatically';

	/// en: 'Downloads are blocked on cellular. Use Wi-Fi or change the setting.'
	String get cellularDownloadBlocked => 'Downloads are blocked on cellular. Use Wi-Fi or change the setting.';

	/// en: 'Maximum Volume'
	String get maxVolume => 'Maximum Volume';

	/// en: 'Allow volume boost above 100% for quiet media'
	String get maxVolumeDescription => 'Allow volume boost above 100% for quiet media';

	/// en: '${percent}%'
	String maxVolumePercent({required Object percent}) => '${percent}%';

	/// en: 'Discord Rich Presence'
	String get discordRichPresence => 'Discord Rich Presence';

	/// en: 'Show what you're watching on Discord'
	String get discordRichPresenceDescription => 'Show what you\'re watching on Discord';

	/// en: 'Services'
	String get services => 'Services';

	/// en: 'Connect MDBList and Seerr'
	String get servicesDescription => 'Connect MDBList and Seerr';

	/// en: 'Reorder and hide libraries'
	String get manageLibrariesDescription => 'Reorder and hide libraries';

	/// en: 'Companion Remote Server'
	String get companionRemoteServer => 'Companion Remote Server';

	/// en: 'Allow mobile devices on your network to control this app'
	String get companionRemoteServerDescription => 'Allow mobile devices on your network to control this app';

	/// en: 'Couldn't start the companion server'
	String get companionRemoteServerStartFailed => 'Couldn\'t start the companion server';

	/// en: 'Couldn't stop the companion server'
	String get companionRemoteServerStopFailed => 'Couldn\'t stop the companion server';

	/// en: 'Auto Picture-in-Picture'
	String get autoPip => 'Auto Picture-in-Picture';

	/// en: 'Automatically enter picture-in-picture when you leave the app during playback'
	String get autoPipDescription => 'Automatically enter picture-in-picture when you leave the app during playback';

	/// en: 'Match Content Frame Rate'
	String get matchContentFrameRate => 'Match Content Frame Rate';

	/// en: 'Match display refresh rate to video content'
	String get matchContentFrameRateDescription => 'Match display refresh rate to video content';

	/// en: 'Surface render mode (trial)'
	String get surfaceRenderMode => 'Surface render mode (trial)';

	/// en: 'Renders the interface directly to a surface instead of a texture. Needs a restart. Turn off if menus, the mini-player, or picture-in-picture hide behind video.'
	String get surfaceRenderModeDescription => 'Renders the interface directly to a surface instead of a texture. Needs a restart. Turn off if menus, the mini-player, or picture-in-picture hide behind video.';

	/// en: 'Storage almost full — guide and artwork limited'
	String get storageAlmostFull => 'Storage almost full — guide and artwork limited';

	/// en: '${free} free. Free some space to restore the full guide and artwork.'
	String storageAlmostFullDetail({required Object free}) => '${free} free. Free some space to restore the full guide and artwork.';

	/// en: '1080p interface mode (trial)'
	String get ui1080pMode => '1080p interface mode (trial)';

	/// en: 'Runs menus and the guide at 1080p and switches up to 4K only while video plays. Turn off if the picture looks soft or the black flash bothers you.'
	String get ui1080pModeDescription => 'Runs menus and the guide at 1080p and switches up to 4K only while video plays. Turn off if the picture looks soft or the black flash bothers you.';

	/// en: 'Match Content Resolution'
	String get matchContentResolution => 'Match Content Resolution';

	/// en: 'Switch the display to the video's native resolution so your TV handles upscaling. Menus and subtitles are upscaled too during playback'
	String get matchContentResolutionDescription => 'Switch the display to the video\'s native resolution so your TV handles upscaling. Menus and subtitles are upscaled too during playback';

	/// en: 'Match Refresh Rate'
	String get matchRefreshRate => 'Match Refresh Rate';

	/// en: 'Match display refresh rate in fullscreen'
	String get matchRefreshRateDescription => 'Match display refresh rate in fullscreen';

	/// en: 'Match Dynamic Range'
	String get matchDynamicRange => 'Match Dynamic Range';

	/// en: 'Switch HDR on for HDR content, then back to SDR'
	String get matchDynamicRangeDescription => 'Switch HDR on for HDR content, then back to SDR';

	/// en: 'Display Switch Delay'
	String get displaySwitchDelay => 'Display Switch Delay';

	/// en: 'Tunneled Playback'
	String get tunneledPlayback => 'Tunneled Playback';

	/// en: 'Use video tunneling. Disable if HDR playback shows black video or motion stutters.'
	String get tunneledPlaybackDescription => 'Use video tunneling. Disable if HDR playback shows black video or motion stutters.';

	/// en: 'Audio Passthrough'
	String get audioPassthrough => 'Audio Passthrough';

	/// en: 'Send Dolby/DTS audio to your receiver or TV without re-encoding, preserving surround sound. Turn off if you have no sound.'
	String get audioPassthroughDescription => 'Send Dolby/DTS audio to your receiver or TV without re-encoding, preserving surround sound. Turn off if you have no sound.';

	/// en: 'Use Apple's native Dolby decoder for Dolby Digital Plus, including Atmos. DTS and TrueHD still play as multichannel PCM. Turn off if you have no sound.'
	String get audioPassthroughDescriptionApple => 'Use Apple\'s native Dolby decoder for Dolby Digital Plus, including Atmos. DTS and TrueHD still play as multichannel PCM. Turn off if you have no sound.';

	/// en: 'Use Apple's native Dolby decoder for Dolby Digital Plus, including Atmos. On iOS, iPadOS and tvOS 26 or later, TrueHD Atmos and DTS:X play as spatial audio. Other DTS and TrueHD tracks play as multichannel PCM. Turn off if you have no sound.'
	String get audioPassthroughDescriptionAppleSpatial => 'Use Apple\'s native Dolby decoder for Dolby Digital Plus, including Atmos. On iOS, iPadOS and tvOS 26 or later, TrueHD Atmos and DTS:X play as spatial audio. Other DTS and TrueHD tracks play as multichannel PCM. Turn off if you have no sound.';

	/// en: 'Off while loudness normalization is on'
	String get audioPassthroughOverriddenByNormalization => 'Off while loudness normalization is on';

	/// en: 'Audio Channels'
	String get audioChannelLimit => 'Audio Channels';

	/// en: 'Mix decoded audio down for speakers, headphones, or HDMI setups that cannot play every channel'
	String get audioChannelLimitDescription => 'Mix decoded audio down for speakers, headphones, or HDMI setups that cannot play every channel';

	/// en: 'Original'
	String get audioChannelLimitOriginal => 'Original';

	/// en: 'Play every channel in the track'
	String get audioChannelLimitOriginalDescription => 'Play every channel in the track';

	/// en: 'Up to 5.1'
	String get audioChannelLimitSurround51 => 'Up to 5.1';

	/// en: 'Mix 7.1 down to 5.1 for TVs and receivers that only take 5.1 PCM. Passthrough is unaffected.'
	String get audioChannelLimitSurround51Description => 'Mix 7.1 down to 5.1 for TVs and receivers that only take 5.1 PCM. Passthrough is unaffected.';

	/// en: 'Stereo'
	String get audioChannelLimitStereo => 'Stereo';

	/// en: 'Mix down to two channels for stereo speakers or headphones. Turns passthrough off.'
	String get audioChannelLimitStereoDescription => 'Mix down to two channels for stereo speakers or headphones. Turns passthrough off.';

	/// en: 'Center Channel Boost'
	String get downmixCenterBoost => 'Center Channel Boost';

	/// en: '${db} dB'
	String downmixCenterBoostValue({required Object db}) => '${db} dB';

	/// en: 'Boost (dB)'
	String get downmixCenterBoostLabel => 'Boost (dB)';

	/// en: 'dB'
	String get downmixCenterBoostShort => 'dB';

	/// en: 'Normalize Volume on Downmix'
	String get audioDownmixNormalize => 'Normalize Volume on Downmix';

	/// en: 'Lower the mix to prevent clipping. Turn off to keep the original volume (may distort loud scenes).'
	String get audioDownmixNormalizeDescription => 'Lower the mix to prevent clipping. Turn off to keep the original volume (may distort loud scenes).';

	/// en: 'Dolby Vision Conversion'
	String get dvConversionMode => 'Dolby Vision Conversion';

	/// en: 'Choose how Dolby Vision Profile 7 files are handled.'
	String get dvConversionModeDescription => 'Choose how Dolby Vision Profile 7 files are handled.';

	/// en: 'Auto'
	String get dvConversionAuto => 'Auto';

	/// en: 'Native / Disabled'
	String get dvConversionNative => 'Native / Disabled';

	/// en: 'P7 → P8.1'
	String get dvConversionDv81 => 'P7 → P8.1';

	/// en: 'P7 → HEVC'
	String get dvConversionHevcStrip => 'P7 → HEVC';

	/// en: 'Use device capability detection and normal fallback behavior'
	String get dvConversionAutoDescription => 'Use device capability detection and normal fallback behavior';

	/// en: 'Force native DV7 and suppress DV conversion retry'
	String get dvConversionNativeDescription => 'Force native DV7 and suppress DV conversion retry';

	/// en: 'Force inline RPU conversion to Dolby Vision profile 8.1'
	String get dvConversionDv81Description => 'Force inline RPU conversion to Dolby Vision profile 8.1';

	/// en: 'Strip Dolby Vision RPU/EL layers and present plain HEVC'
	String get dvConversionHevcStripDescription => 'Strip Dolby Vision RPU/EL layers and present plain HEVC';

	/// en: 'Disable Dolby Vision'
	String get disableDolbyVision => 'Disable Dolby Vision';

	/// en: 'Play the file's HDR10 or HLG layer instead of Dolby Vision, when it has one'
	String get disableDolbyVisionDescription => 'Play the file\'s HDR10 or HLG layer instead of Dolby Vision, when it has one';

	/// en: 'HDR to SDR Conversion'
	String get hdrSdrConversion => 'HDR to SDR Conversion';

	/// en: 'Choose what converts HDR video when the display can't show HDR.'
	String get hdrSdrConversionDescription => 'Choose what converts HDR video when the display can\'t show HDR.';

	/// en: 'Auto'
	String get hdrSdrConversionAuto => 'Auto';

	/// en: 'Device on Android 9 and later, player on older versions'
	String get hdrSdrConversionAutoDescription => 'Device on Android 9 and later, player on older versions';

	/// en: 'Device'
	String get hdrSdrConversionDevice => 'Device';

	/// en: 'Your device's video hardware converts it. Fastest, but colors depend on the device'
	String get hdrSdrConversionDeviceDescription => 'Your device\'s video hardware converts it. Fastest, but colors depend on the device';

	/// en: 'Player'
	String get hdrSdrConversionPlayer => 'Player';

	/// en: 'The player converts it. Consistent colors, but 4K may stutter on low-end TV boxes'
	String get hdrSdrConversionPlayerDescription => 'The player converts it. Consistent colors, but 4K may stutter on low-end TV boxes';

	/// en: 'Deinterlacing'
	String get deinterlace => 'Deinterlacing';

	/// en: 'Remove combing artifacts from interlaced video (mpv player only)'
	String get deinterlaceDescription => 'Remove combing artifacts from interlaced video (mpv player only)';

	/// en: 'Off'
	String get deinterlaceOff => 'Off';

	/// en: 'Show interlaced video as it is decoded'
	String get deinterlaceOffDescription => 'Show interlaced video as it is decoded';

	/// en: 'Video'
	String get deinterlaceVideo => 'Video';

	/// en: 'Turn each field into a full frame. For video shot for TV, like sports, news, and concerts'
	String get deinterlaceVideoDescription => 'Turn each field into a full frame. For video shot for TV, like sports, news, and concerts';

	/// en: 'Film'
	String get deinterlaceFilm => 'Film';

	/// en: 'Restore the original frames of film and animation telecined to 29.97 fps, common on NTSC DVDs. Video shot for TV stutters. Live TV uses Video'
	String get deinterlaceFilmDescription => 'Restore the original frames of film and animation telecined to 29.97 fps, common on NTSC DVDs. Video shot for TV stutters. Live TV uses Video';

	/// en: 'Ask for profile on app open'
	String get requireProfileSelectionOnOpen => 'Ask for profile on app open';

	/// en: 'Show profile selection every time the app is opened'
	String get requireProfileSelectionOnOpenDescription => 'Show profile selection every time the app is opened';

	/// en: 'Force TV mode'
	String get forceTvMode => 'Force TV mode';

	/// en: 'Force TV layout. For devices that don't auto-detect. Requires restart.'
	String get forceTvModeDescription => 'Force TV layout. For devices that don\'t auto-detect. Requires restart.';

	/// en: 'Start in fullscreen'
	String get startInFullscreen => 'Start in fullscreen';

	/// en: 'Open PlenTV in fullscreen mode at launch'
	String get startInFullscreenDescription => 'Open PlenTV in fullscreen mode at launch';

	/// en: 'Exit fullscreen on player close'
	String get exitFullscreenOnPlayerClose => 'Exit fullscreen on player close';

	/// en: 'Automatically exit fullscreen when closing the video player'
	String get exitFullscreenOnPlayerCloseDescription => 'Automatically exit fullscreen when closing the video player';

	/// en: 'Auto-Hide Performance Overlay'
	String get autoHidePerformanceOverlay => 'Auto-Hide Performance Overlay';

	/// en: 'Fade the performance overlay with the playback controls'
	String get autoHidePerformanceOverlayDescription => 'Fade the performance overlay with the playback controls';

	/// en: 'Always show the 3D button'
	String get show3dButtonDebug => 'Always show the 3D button';

	/// en: 'Show the 3D button on every video, on any device, even when no 3D file was detected. A debug switch — it does not turn on 3D by itself.'
	String get show3dButtonDebugDescription => 'Show the 3D button on every video, on any device, even when no 3D file was detected. A debug switch — it does not turn on 3D by itself.';

	/// en: 'Cable box guide (beta)'
	String get cableBoxGuideBeta => 'Cable box guide (beta)';

	/// en: 'Switch the Live TV tab to a cable-box style guide, with channel groups, a preview window and programme details on one screen. TV, tablet and Quest only — the phone keeps the usual guide. Turn it off to go back.'
	String get cableBoxGuideBetaDescription => 'Switch the Live TV tab to a cable-box style guide, with channel groups, a preview window and programme details on one screen. TV, tablet and Quest only — the phone keeps the usual guide. Turn it off to go back.';

	/// en: 'Cable box guide'
	String get cableBoxGuideGroup => 'Cable box guide';

	/// en: 'Import favourites from TiviMate'
	String get tivimateImport => 'Import favourites from TiviMate';

	/// en: 'Import your TiviMate favourites from a .tmb backup file into one of your connections. Live TV only — movies and series are not imported.'
	String get tivimateImportDescription => 'Import your TiviMate favourites from a .tmb backup file into one of your connections. Live TV only — movies and series are not imported.';

	/// en: 'Choose backup file'
	String get tivimateImportPickFile => 'Choose backup file';

	/// en: 'Pick a TiviMate .tmb backup file (Premium backup). The file contains your provider login — it is read on this device only and never uploaded.'
	String get tivimateImportPickHint => 'Pick a TiviMate .tmb backup file (Premium backup). The file contains your provider login — it is read on this device only and never uploaded.';

	/// en: 'Reading backup…'
	String get tivimateImportReading => 'Reading backup…';

	/// en: 'Couldn't open that file.'
	String get tivimateImportPickFailed => 'Couldn\'t open that file.';

	/// en: 'PlenTV couldn't read that file from where it sits. Move it to the Downloads folder and pick it again.'
	String get tivimateImportReadFailed => 'PlenTV couldn\'t read that file from where it sits. Move it to the Downloads folder and pick it again.';

	/// en: 'The import failed. Nothing was changed.'
	String get tivimateImportFailed => 'The import failed. Nothing was changed.';

	/// en: 'Sources in this backup'
	String get tivimateImportSources => 'Sources in this backup';

	/// en: 'No sources found in this backup.'
	String get tivimateImportNoSources => 'No sources found in this backup.';

	/// en: 'Disabled in TiviMate'
	String get tivimateImportDisabled => 'Disabled in TiviMate';

	/// en: 'Matched: ${name}'
	String tivimateImportMatched({required Object name}) => 'Matched: ${name}';

	/// en: 'No matching connection'
	String get tivimateImportNoMatch => 'No matching connection';

	/// en: 'Import into'
	String get tivimateImportTarget => 'Import into';

	/// en: 'Add an Xtream or M3U connection first — there is nowhere to import into.'
	String get tivimateImportNoConnections => 'Add an Xtream or M3U connection first — there is nowhere to import into.';

	/// en: 'Replace existing favourites'
	String get tivimateImportReplace => 'Replace existing favourites';

	/// en: 'Off: add to your existing favourites. On: replace them with the imported ones.'
	String get tivimateImportReplaceDescription => 'Off: add to your existing favourites. On: replace them with the imported ones.';

	/// en: 'Import favourites'
	String get tivimateImportButton => 'Import favourites';

	/// en: 'Importing…'
	String get tivimateImporting => 'Importing…';

	/// en: 'This source has no favourite channels.'
	String get tivimateImportNoFavourites => 'This source has no favourite channels.';

	/// en: 'Import done'
	String get tivimateImportDoneTitle => 'Import done';

	/// en: 'Imported ${imported} favourites from ${source} into ${target}.'
	String tivimateImportDone({required Object imported, required Object source, required Object target}) => 'Imported ${imported} favourites from ${source} into ${target}.';

	/// en: '${count} were already favourites.'
	String tivimateImportAlreadyPresent({required Object count}) => '${count} were already favourites.';

	/// en: '${count} skipped:'
	String tivimateImportSkipped({required Object count}) => '${count} skipped:';

	/// en: 'name matched ${count} channels'
	String tivimateImportSkippedAmbiguous({required Object count}) => 'name matched ${count} channels';

	/// en: 'no match in this connection'
	String get tivimateImportSkippedNotFound => 'no match in this connection';

	/// en: 'Choose a backup file'
	String get tivimateImportPickBackupTitle => 'Choose a backup file';

	/// en: 'No backup files found in Downloads or on attached storage.'
	String get tivimateImportPickBackupEmpty => 'No backup files found in Downloads or on attached storage.';

	/// en: 'Refresh'
	String get tivimateImportPickBackupRefresh => 'Refresh';

	/// en: 'Allow access to files'
	String get tivimateImportPickBackupAllowAccess => 'Allow access to files';

	/// en: 'PlenTV needs access to your files to list your TiviMate backups. Open settings and turn on "Allow access to all files", then come back here.'
	String get tivimateImportPickBackupAllowAccessDescription => 'PlenTV needs access to your files to list your TiviMate backups. Open settings and turn on "Allow access to all files", then come back here.';

	/// en: 'Couldn't open the settings page — open TV Settings, go to Apps, choose PlenTV, and turn on "Allow access to all files".'
	String get tivimateImportPickBackupAllowAccessFailed => 'Couldn\'t open the settings page — open TV Settings, go to Apps, choose PlenTV, and turn on "Allow access to all files".';

	/// en: 'Couldn't open the settings page — on the Fire TV Stick, go to Settings, then Applications, then Manage Installed Applications, choose PlenTV, then Permissions, and turn on Storage.'
	String get tivimateImportPickBackupAllowAccessFailedLegacy => 'Couldn\'t open the settings page — on the Fire TV Stick, go to Settings, then Applications, then Manage Installed Applications, choose PlenTV, then Permissions, and turn on Storage.';

	/// en: 'Guide size'
	String get guideSize => 'Guide size';

	/// en: 'Compact'
	String get guideSizeCompact => 'Compact';

	/// en: 'Standard'
	String get guideSizeStandard => 'Standard';

	/// en: 'Large'
	String get guideSizeLarge => 'Large';

	/// en: 'Remember panel size'
	String get panelWindowMemory => 'Remember panel size';

	/// en: 'On a Quest headset, reopen the panel at the size you left it instead of the default size. Turn it off to always start at the default size.'
	String get panelWindowMemoryDescription => 'On a Quest headset, reopen the panel at the size you left it instead of the default size. Turn it off to always start at the default size.';

	/// en: 'Show Navigation Bar Labels'
	String get showNavBarLabels => 'Show Navigation Bar Labels';

	/// en: 'Display text labels under navigation bar icons'
	String get showNavBarLabelsDescription => 'Display text labels under navigation bar icons';

	/// en: 'Startup Section'
	String get startupSection => 'Startup Section';

	/// en: 'Show Explore Tab'
	String get showExploreTab => 'Show Explore Tab';

	/// en: 'Display the Explore tab with content from Plex Discover and connected trackers'
	String get showExploreTabDescription => 'Display the Explore tab with content from Plex Discover and connected trackers';

	/// en: 'Default tab'
	String get liveTvDefaultTab => 'Default tab';

	/// en: 'General'
	String get general => 'General';

	/// en: 'Language, startup, and window behavior'
	String get generalDescription => 'Language, startup, and window behavior';

	/// en: 'Language & Region'
	String get languageAndRegion => 'Language & Region';

	/// en: 'Startup'
	String get startup => 'Startup';

	/// en: 'Display'
	String get display => 'Display';

	/// en: 'Library & Cards'
	String get libraryAndCards => 'Library & Cards';

	/// en: 'Home Screen'
	String get homeScreen => 'Home Screen';

	/// en: 'Navigation'
	String get navigation => 'Navigation';

	/// en: 'Window'
	String get window => 'Window';

	/// en: 'Player'
	String get player => 'Player';

	/// en: 'Video & Display'
	String get videoAndDisplay => 'Video & Display';

	/// en: 'Audio'
	String get audio => 'Audio';

	/// en: 'Quality'
	String get quality => 'Quality';

	/// en: 'Subtitles'
	String get subtitles => 'Subtitles';

	/// en: 'Seek & Timing'
	String get seekAndTiming => 'Seek & Timing';

	/// en: 'Behavior'
	String get behavior => 'Behavior';

	/// en: 'Gestures'
	String get gestures => 'Gestures';

	/// en: 'Brightness Swipe'
	String get gestureBrightnessSwipe => 'Brightness Swipe';

	/// en: 'Swipe up or down on the left edge to adjust brightness'
	String get gestureBrightnessSwipeDescription => 'Swipe up or down on the left edge to adjust brightness';

	/// en: 'Volume Swipe'
	String get gestureVolumeSwipe => 'Volume Swipe';

	/// en: 'Swipe up or down on the right edge to adjust volume'
	String get gestureVolumeSwipeDescription => 'Swipe up or down on the right edge to adjust volume';

	/// en: 'Pinch to Zoom'
	String get gesturePinchToZoom => 'Pinch to Zoom';

	/// en: 'Pinch on the video to zoom in or out'
	String get gesturePinchToZoomDescription => 'Pinch on the video to zoom in or out';

	/// en: 'Remember Brightness Level'
	String get rememberBrightnessLevel => 'Remember Brightness Level';

	/// en: 'Start playback at the brightness set by the last swipe'
	String get rememberBrightnessLevelDescription => 'Start playback at the brightness set by the last swipe';

	/// en: 'Controls'
	String get controls => 'Controls';

	/// en: 'Remember Player Changes'
	String get rememberPlayerChanges => 'Remember Player Changes';

	/// en: 'Where a change made during playback is saved and reapplied from'
	String get rememberPlayerChangesDescription => 'Where a change made during playback is saved and reapplied from';

	/// en: 'Playback Speed'
	String get scopePlaybackSpeed => 'Playback Speed';

	/// en: 'Shader Preset'
	String get scopeShaderPreset => 'Shader Preset';

	/// en: 'Aspect Ratio'
	String get scopeAspectRatio => 'Aspect Ratio';

	/// en: 'Audio & Subtitle Sync'
	String get scopeSyncOffsets => 'Audio & Subtitle Sync';

	/// en: 'Don't save'
	String get playerScopeOff => 'Don\'t save';

	/// en: 'Everywhere'
	String get playerScopeGlobal => 'Everywhere';

	/// en: 'Per library'
	String get playerScopeLibrary => 'Per library';

	/// en: 'Per show or movie'
	String get playerScopeTitle => 'Per show or movie';

	/// en: 'Export PlenTV settings'
	String get exportDialogTitle => 'Export PlenTV settings';

	/// en: 'Zoom'
	String get scopeZoom => 'Zoom';

	/// en: 'Where the guide opens'
	String get guideOpenPosition => 'Where the guide opens';

	/// en: 'First channel'
	String get guideOpenChannel1 => 'First channel';

	/// en: 'Where I left off'
	String get guideOpenResume => 'Where I left off';

	/// en: 'Show episode name in programme cells'
	String get guideShowEpisodeLine => 'Show episode name in programme cells';

	/// en: 'Under each programme title, show the episode name or number (for example S1E2) instead of the description. Programmes with no episode name or number show no second line.'
	String get guideShowEpisodeLineDescription => 'Under each programme title, show the episode name or number (for example S1E2) instead of the description. Programmes with no episode name or number show no second line.';

	/// en: 'Mini-player engine'
	String get miniPlayerEngine => 'Mini-player engine';

	/// en: 'ExoPlayer (SurfaceView)'
	String get miniPlayerEngineExoPlayerSurface => 'ExoPlayer (SurfaceView)';

	/// en: 'ExoPlayer (Flutter Texture)'
	String get miniPlayerEngineExoPlayerTexture => 'ExoPlayer (Flutter Texture)';

	/// en: 'ExoPlayer (TextureView)'
	String get miniPlayerEngineExoPlayerTextureView => 'ExoPlayer (TextureView)';

	/// en: 'fvp (libmdk)'
	String get miniPlayerEngineFvp => 'fvp (libmdk)';

	/// en: 'libVLC'
	String get miniPlayerEngineVlc => 'libVLC';

	/// en: 'GSY (IJK kernel)'
	String get miniPlayerEngineGsy => 'GSY (IJK kernel)';
}

// Path: themeEditor
class Translations$themeEditor$en {
	Translations$themeEditor$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Built-in'
	String get builtIn => 'Built-in';

	/// en: 'Presets'
	String get presets => 'Presets';

	/// en: 'Custom'
	String get custom => 'Custom';

	/// en: 'Not created yet'
	String get customEmpty => 'Not created yet';

	/// en: 'Edit custom theme'
	String get editCustom => 'Edit custom theme';

	/// en: 'Choose every color yourself'
	String get editCustomDescription => 'Choose every color yourself';

	/// en: 'Unlock with Supporter'
	String get locked => 'Unlock with Supporter';

	/// en: 'Saved — unlocks with Supporter'
	String get savedLocked => 'Saved — unlocks with Supporter';

	/// en: 'Custom Theme'
	String get title => 'Custom Theme';

	/// en: 'Start from'
	String get startFrom => 'Start from';

	/// en: 'Copy all colors from another theme'
	String get startFromDescription => 'Copy all colors from another theme';

	/// en: 'Colors'
	String get colors => 'Colors';

	/// en: 'Preview'
	String get preview => 'Preview';

	late final Translations$themeEditor$slots$en slots = Translations$themeEditor$slots$en.internal(_root);

	/// en: 'Opacity'
	String get opacity => 'Opacity';

	/// en: '#RRGGBB or #AARRGGBB'
	String get hexHint => '#RRGGBB or #AARRGGBB';

	/// en: 'From other themes'
	String get fromOtherThemes => 'From other themes';

	/// en: '${theme} ${color}'
	String swatchLabel({required Object theme, required Object color}) => '${theme} ${color}';

	late final Translations$themeEditor$contrast$en contrast = Translations$themeEditor$contrast$en.internal(_root);

	/// en: '${pair}: ${ratio}:1, below the recommended ${minimum}:1'
	String lowContrast({required Object pair, required Object ratio, required Object minimum}) => '${pair}: ${ratio}:1, below the recommended ${minimum}:1';

	/// en: 'Discard changes?'
	String get discardTitle => 'Discard changes?';

	/// en: 'Your unsaved color changes will be lost.'
	String get discardMessage => 'Your unsaved color changes will be lost.';

	/// en: 'Discard'
	String get discard => 'Discard';

	/// en: 'Episode ${number}'
	String previewCardTitle({required Object number}) => 'Episode ${number}';

	/// en: '${minutes} min left'
	String previewCardSubtitle({required Object minutes}) => '${minutes} min left';

	/// en: 'Autoplay'
	String get previewSwitch => 'Autoplay';

	/// en: 'Secondary text reads like this'
	String get previewMutedText => 'Secondary text reads like this';
}

// Path: search
class Translations$search$en {
	Translations$search$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Search movies, shows, music...'
	String get hint => 'Search movies, shows, music...';

	/// en: 'Try a different search term'
	String get tryDifferentTerm => 'Try a different search term';

	/// en: 'Search your media'
	String get searchYourMedia => 'Search your media';

	/// en: 'Enter a title, actor, or keyword'
	String get enterTitleActorOrKeyword => 'Enter a title, actor, or keyword';

	/// en: 'People'
	String get people => 'People';

	/// en: 'All libraries'
	String get allLibraries => 'All libraries';

	/// en: 'No results in ${library}'
	String noResultsInLibrary({required Object library}) => 'No results in ${library}';

	/// en: '(one) {1 matching title is in a category you turned off} (other) {${count} matching titles are in categories you turned off}'
	String hiddenByCategoryFilter({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 matching title is in a category you turned off',
		other: '${count} matching titles are in categories you turned off',
	);

	/// en: '(one) {1 matching title is in the ${group} group, which you turned off} (other) {${count} matching titles are in the ${group} group, which you turned off}'
	String hiddenByCategoryFilterGroup({required num n, required Object group, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 matching title is in the ${group} group, which you turned off',
		other: '${count} matching titles are in the ${group} group, which you turned off',
	);

	/// en: '(one) {1 matching title is in the ${groups} groups, which you turned off} (other) {${count} matching titles are in the ${groups} groups, which you turned off}'
	String hiddenByCategoryFilterGroups({required num n, required Object groups, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 matching title is in the ${groups} groups, which you turned off',
		other: '${count} matching titles are in the ${groups} groups, which you turned off',
	);
}

// Path: hotkeys
class Translations$hotkeys$en {
	Translations$hotkeys$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Set Shortcut for ${actionName}'
	String setShortcutFor({required Object actionName}) => 'Set Shortcut for ${actionName}';

	/// en: 'Clear shortcut'
	String get clearShortcut => 'Clear shortcut';

	/// en: 'No shortcut set'
	String get noShortcutSet => 'No shortcut set';

	/// en: 'Current shortcut:'
	String get currentShortcut => 'Current shortcut:';

	/// en: 'Select to record a shortcut'
	String get pressToRecord => 'Select to record a shortcut';

	/// en: 'Press the shortcut now'
	String get recordingShortcut => 'Press the shortcut now';

	late final Translations$hotkeys$actions$en actions = Translations$hotkeys$actions$en.internal(_root);
}

// Path: fileInfo
class Translations$fileInfo$en {
	Translations$fileInfo$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'File Info'
	String get title => 'File Info';

	/// en: 'Overview'
	String get overview => 'Overview';

	/// en: 'Video'
	String get video => 'Video';

	/// en: 'Audio'
	String get audio => 'Audio';

	/// en: 'Subtitles'
	String get subtitles => 'Subtitles';

	/// en: 'Embedded Images'
	String get images => 'Embedded Images';

	/// en: 'Data Streams'
	String get dataStreams => 'Data Streams';

	/// en: 'Lyrics'
	String get lyrics => 'Lyrics';

	/// en: 'File'
	String get file => 'File';

	/// en: 'Attachments'
	String get attachments => 'Attachments';

	/// en: 'Delivery'
	String get delivery => 'Delivery';

	/// en: 'Version ${index} of ${count}'
	String versionCounter({required Object index, required Object count}) => 'Version ${index} of ${count}';

	/// en: 'File ${index} of ${count}'
	String fileCounter({required Object index, required Object count}) => 'File ${index} of ${count}';

	/// en: 'The server reported no streams for this file.'
	String get noStreams => 'The server reported no streams for this file.';

	/// en: 'Copy path'
	String get copyPath => 'Copy path';

	/// en: 'File path copied'
	String get pathCopied => 'File path copied';

	/// en: 'Codec'
	String get codec => 'Codec';

	/// en: 'Codec Tag'
	String get codecTag => 'Codec Tag';

	/// en: 'Resolution'
	String get resolution => 'Resolution';

	/// en: 'Coded Resolution'
	String get codedResolution => 'Coded Resolution';

	/// en: 'Bitrate'
	String get bitrate => 'Bitrate';

	/// en: 'Frame Rate'
	String get frameRate => 'Frame Rate';

	/// en: 'Rotation'
	String get rotation => 'Rotation';

	/// en: 'Comment'
	String get comment => 'Comment';

	/// en: 'Audio Description'
	String get audioDescription => 'Audio Description';

	/// en: 'Header Compression'
	String get headerCompression => 'Header Compression';

	/// en: 'Sidecar File'
	String get sidecarFile => 'Sidecar File';

	/// en: 'Transport Timestamp'
	String get transportTimestamp => 'Transport Timestamp';

	/// en: 'Display Offset'
	String get displayOffset => 'Display Offset';

	/// en: 'Preview Failure Code'
	String get previewFailureCode => 'Preview Failure Code';

	/// en: 'Preview Retries'
	String get previewRetries => 'Preview Retries';

	/// en: 'Aspect Ratio'
	String get aspectRatio => 'Aspect Ratio';

	/// en: 'Pixel Aspect Ratio'
	String get pixelAspectRatio => 'Pixel Aspect Ratio';

	/// en: 'Profile'
	String get profile => 'Profile';

	/// en: 'Level'
	String get level => 'Level';

	/// en: 'Bit Depth'
	String get bitDepth => 'Bit Depth';

	/// en: 'Pixel Format'
	String get pixelFormat => 'Pixel Format';

	/// en: 'Color Space'
	String get colorSpace => 'Color Space';

	/// en: 'Color Range'
	String get colorRange => 'Color Range';

	/// en: 'Color Primaries'
	String get colorPrimaries => 'Color Primaries';

	/// en: 'Color Transfer'
	String get colorTransfer => 'Color Transfer';

	/// en: 'Chroma Subsampling'
	String get chromaSubsampling => 'Chroma Subsampling';

	/// en: 'Chroma Location'
	String get chromaLocation => 'Chroma Location';

	/// en: 'Scan Type'
	String get scanType => 'Scan Type';

	/// en: 'Interlaced'
	String get interlaced => 'Interlaced';

	/// en: 'Anamorphic'
	String get anamorphic => 'Anamorphic';

	/// en: 'Reference Frames'
	String get referenceFrames => 'Reference Frames';

	/// en: 'Dynamic Range'
	String get dynamicRange => 'Dynamic Range';

	/// en: 'Dolby Vision'
	String get dolbyVision => 'Dolby Vision';

	/// en: 'Dolby Vision Level'
	String get dolbyVisionLevel => 'Dolby Vision Level';

	/// en: 'Dolby Vision Version'
	String get dolbyVisionVersion => 'Dolby Vision Version';

	/// en: 'Dolby Vision Layers'
	String get dolbyVisionLayers => 'Dolby Vision Layers';

	/// en: 'Base Layer Compatibility'
	String get baseLayerCompatibility => 'Base Layer Compatibility';

	/// en: 'AVC Bitstream'
	String get avcBitstream => 'AVC Bitstream';

	/// en: 'NAL Length Size'
	String get nalLengthSize => 'NAL Length Size';

	/// en: 'Custom Scaling Matrix'
	String get scalingMatrix => 'Custom Scaling Matrix';

	/// en: 'Stream Identifier'
	String get streamIdentifier => 'Stream Identifier';

	/// en: 'Stream Index'
	String get streamIndex => 'Stream Index';

	/// en: 'Stream ID'
	String get streamId => 'Stream ID';

	/// en: 'Language'
	String get language => 'Language';

	/// en: 'Language Code'
	String get languageCode => 'Language Code';

	/// en: 'Track Title'
	String get streamTitle => 'Track Title';

	/// en: 'Channels'
	String get channels => 'Channels';

	/// en: 'Sample Rate'
	String get sampleRate => 'Sample Rate';

	/// en: 'Spatial Audio'
	String get spatialAudio => 'Spatial Audio';

	/// en: 'Text Based'
	String get textBased => 'Text Based';

	/// en: 'Sidecar Format'
	String get subtitleFormat => 'Sidecar Format';

	/// en: 'Provider'
	String get provider => 'Provider';

	/// en: 'Match Score'
	String get matchScore => 'Match Score';

	/// en: 'Can Be Served Separately'
	String get externalDelivery => 'Can Be Served Separately';

	/// en: 'Sidecar Path'
	String get sidecarPath => 'Sidecar Path';

	/// en: 'Copied From'
	String get sourceStream => 'Copied From';

	/// en: 'Temporary'
	String get temporary => 'Temporary';

	/// en: 'Time Base'
	String get timeBase => 'Time Base';

	/// en: 'Overall Bitrate'
	String get overallBitrate => 'Overall Bitrate';

	/// en: 'Path'
	String get path => 'Path';

	/// en: 'File Name'
	String get fileName => 'File Name';

	/// en: 'Size'
	String get size => 'Size';

	/// en: 'Total Size'
	String get totalSize => 'Total Size';

	/// en: 'Container'
	String get container => 'Container';

	/// en: 'Duration'
	String get duration => 'Duration';

	/// en: 'Preview Thumbnails'
	String get previewThumbnails => 'Preview Thumbnails';

	/// en: 'Preview Index'
	String get previewIndex => 'Preview Index';

	/// en: 'Packet Length'
	String get packetLength => 'Packet Length';

	/// en: 'File Present'
	String get filePresent => 'File Present';

	/// en: 'Readable by Server'
	String get fileReadable => 'Readable by Server';

	/// en: 'Stream Path'
	String get streamPath => 'Stream Path';

	/// en: 'Optimized for Streaming'
	String get optimizedForStreaming => 'Optimized for Streaming';

	/// en: '64-bit Offsets'
	String get has64bitOffsets => '64-bit Offsets';

	/// en: 'Protocol'
	String get protocol => 'Protocol';

	/// en: 'Media Type'
	String get mediaType => 'Media Type';

	/// en: 'Source Kind'
	String get sourceKind => 'Source Kind';

	/// en: 'Optimized Version'
	String get optimizedVersion => 'Optimized Version';

	/// en: 'Optimization Target'
	String get optimizationTarget => 'Optimization Target';

	/// en: 'Deleted'
	String get deletedAt => 'Deleted';

	/// en: 'Remote Source'
	String get remoteSource => 'Remote Source';

	/// en: 'Infinite Stream'
	String get infiniteStream => 'Infinite Stream';

	/// en: 'Direct Play'
	String get directPlay => 'Direct Play';

	/// en: 'Direct Stream'
	String get directStream => 'Direct Stream';

	/// en: 'Transcoding'
	String get transcoding => 'Transcoding';

	/// en: 'ETag'
	String get etag => 'ETag';

	/// en: 'Version ID'
	String get versionId => 'Version ID';

	/// en: 'File ID'
	String get fileId => 'File ID';

	/// en: 'Default Audio Track'
	String get defaultAudioTrack => 'Default Audio Track';

	/// en: 'Default Subtitle Track'
	String get defaultSubtitleTrack => 'Default Subtitle Track';

	/// en: 'Off'
	String get subtitlesOff => 'Off';

	/// en: 'Default'
	String get flagDefault => 'Default';

	/// en: 'Forced'
	String get flagForced => 'Forced';

	/// en: 'Selected'
	String get flagSelected => 'Selected';

	/// en: 'External'
	String get flagExternal => 'External';

	/// en: 'Hearing impaired'
	String get flagHearingImpaired => 'Hearing impaired';

	/// en: 'Dub'
	String get flagDub => 'Dub';

	/// en: 'Original'
	String get flagOriginal => 'Original';

	/// en: 'Mono'
	String get channelsMono => 'Mono';

	/// en: 'Profile ${profile}'
	String dolbyVisionProfile({required Object profile}) => 'Profile ${profile}';
}

// Path: mediaMenu
class Translations$mediaMenu$en {
	Translations$mediaMenu$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Mark as Watched'
	String get markAsWatched => 'Mark as Watched';

	/// en: 'Mark as Unwatched'
	String get markAsUnwatched => 'Mark as Unwatched';

	/// en: 'Remove from Continue Watching'
	String get removeFromContinueWatching => 'Remove from Continue Watching';

	/// en: 'View details'
	String get viewDetails => 'View details';

	/// en: 'Go to series'
	String get goToSeries => 'Go to series';

	/// en: 'Shuffle Play'
	String get shufflePlay => 'Shuffle Play';

	/// en: 'Shuffle not available offline'
	String get shuffleNotAvailableOffline => 'Shuffle not available offline';

	/// en: 'File Info'
	String get fileInfo => 'File Info';

	/// en: 'Category unknown'
	String get iptvCategoryUnknown => 'Category unknown';

	/// en: 'This item has no provider category, so there is nothing to turn off.'
	String get iptvCategoryUnknownDetail => 'This item has no provider category, so there is nothing to turn off.';

	/// en: 'Hide this category?'
	String get hideIptvCategoryTitle => 'Hide this category?';

	/// en: 'Movies and series in ${name} will be hidden. You can turn this category back on in IPTV settings.'
	String hideIptvCategoryMessage({required Object name}) => 'Movies and series in ${name} will be hidden. You can turn this category back on in IPTV settings.';

	/// en: 'Category ${name} hidden'
	String iptvCategoryHidden({required Object name}) => 'Category ${name} hidden';

	/// en: 'Delete episode from server'
	String get deleteEpisodeFromServer => 'Delete episode from server';

	/// en: 'Delete season from server'
	String get deleteSeasonFromServer => 'Delete season from server';

	/// en: 'Delete show from server'
	String get deleteShowFromServer => 'Delete show from server';

	/// en: 'Delete movie from server'
	String get deleteMovieFromServer => 'Delete movie from server';

	/// en: 'Delete this episode?'
	String get deleteEpisodeTitle => 'Delete this episode?';

	/// en: 'Delete this season?'
	String get deleteSeasonTitle => 'Delete this season?';

	/// en: 'Delete this show?'
	String get deleteShowTitle => 'Delete this show?';

	/// en: 'Delete this movie?'
	String get deleteMovieTitle => 'Delete this movie?';

	/// en: 'Delete episode'
	String get deleteEpisodeConfirm => 'Delete episode';

	/// en: 'Delete season'
	String get deleteSeasonConfirm => 'Delete season';

	/// en: 'Delete show'
	String get deleteShowConfirm => 'Delete show';

	/// en: 'Delete movie'
	String get deleteMovieConfirm => 'Delete movie';

	/// en: 'Delete anyway'
	String get deleteAnyway => 'Delete anyway';

	/// en: 'Permanently delete ${title} from your server?'
	String confirmDeleteTarget({required Object title}) => 'Permanently delete ${title} from your server?';

	/// en: 'This includes all episodes and their files.'
	String get deleteMultipleWarning => 'This includes all episodes and their files.';

	/// en: '(one) {This deletes all ${n} episode in it, and its file.} (other) {This deletes all ${n} episodes in it, and their files.}'
	String deleteEpisodeCountWarning({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'This deletes all ${n} episode in it, and its file.',
		other: 'This deletes all ${n} episodes in it, and their files.',
	);

	/// en: '(one) {This item is stored as ${n} file, which will be deleted.} (other) {This item is stored across ${n} files, and all of them will be deleted.}'
	String deleteMultiPartWarning({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'This item is stored as ${n} file, which will be deleted.',
		other: 'This item is stored across ${n} files, and all of them will be deleted.',
	);

	/// en: '(one) {${n} other episode is stored in the same file and will be deleted too:} (other) {${n} other episodes are stored in the same file and will be deleted too:}'
	String deleteSharedFileHeading({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} other episode is stored in the same file and will be deleted too:',
		other: '${n} other episodes are stored in the same file and will be deleted too:',
	);

	/// en: 'PlenTV could not check which files this will remove, so it may delete more than the item named above. Cancel and try again, or delete anyway.'
	String get deleteScopeUnverifiedProbeFailed => 'PlenTV could not check which files this will remove, so it may delete more than the item named above. Cancel and try again, or delete anyway.';

	/// en: 'Your server did not provide file details for this item, so PlenTV cannot check which files this will remove. It may delete more than the item named above.'
	String get deleteScopeUnverifiedNoFileInfo => 'Your server did not provide file details for this item, so PlenTV cannot check which files this will remove. It may delete more than the item named above.';

	/// en: 'Media item deleted successfully'
	String get mediaDeletedSuccessfully => 'Media item deleted successfully';

	/// en: 'Failed to delete media item'
	String get mediaFailedToDelete => 'Failed to delete media item';

	/// en: 'Rate'
	String get rate => 'Rate';

	/// en: 'Play from Beginning'
	String get playFromBeginning => 'Play from Beginning';

	/// en: 'Play Version...'
	String get playVersion => 'Play Version...';

	/// en: 'Add to favourites'
	String get addToFavorites => 'Add to favourites';

	/// en: 'Remove from favourites'
	String get removeFromFavorites => 'Remove from favourites';
}

// Path: rateSheet
class Translations$rateSheet$en {
	Translations$rateSheet$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Rate'
	String get title => 'Rate';

	/// en: 'Server'
	String get server => 'Server';

	/// en: 'Favorite'
	String get favorite => 'Favorite';

	/// en: 'Favorited'
	String get favorited => 'Favorited';

	/// en: 'Saved'
	String get saved => 'Saved';

	/// en: 'No match found'
	String get notAvailable => 'No match found';

	/// en: 'Connect a service in Settings to rate there.'
	String get noConnectedServices => 'Connect a service in Settings to rate there.';
}

// Path: accessibility
class Translations$accessibility$en {
	Translations$accessibility$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '${title}, movie'
	String mediaCardMovie({required Object title}) => '${title}, movie';

	/// en: '${title}, TV show'
	String mediaCardShow({required Object title}) => '${title}, TV show';

	/// en: '${title}, ${episodeInfo}'
	String mediaCardEpisode({required Object title, required Object episodeInfo}) => '${title}, ${episodeInfo}';

	/// en: '${title}, ${seasonInfo}'
	String mediaCardSeason({required Object title, required Object seasonInfo}) => '${title}, ${seasonInfo}';

	/// en: 'watched'
	String get mediaCardWatched => 'watched';

	/// en: '${percent} percent watched'
	String mediaCardPartiallyWatched({required Object percent}) => '${percent} percent watched';

	/// en: 'unwatched'
	String get mediaCardUnwatched => 'unwatched';

	/// en: 'Tap to play'
	String get tapToPlay => 'Tap to play';

	/// en: 'Decrease'
	String get decrease => 'Decrease';

	/// en: 'Increase'
	String get increase => 'Increase';

	/// en: 'Decrease ${label}'
	String decreaseValue({required Object label}) => 'Decrease ${label}';

	/// en: 'Increase ${label}'
	String increaseValue({required Object label}) => 'Increase ${label}';

	/// en: 'Hue'
	String get hue => 'Hue';

	/// en: 'Saturation'
	String get saturation => 'Saturation';

	/// en: 'Brightness'
	String get brightness => 'Brightness';

	/// en: 'Hex color'
	String get hexColor => 'Hex color';

	/// en: 'Expand text'
	String get expandText => 'Expand text';

	/// en: 'Collapse text'
	String get collapseText => 'Collapse text';

	/// en: 'Alphabet navigation'
	String get alphabetNavigation => 'Alphabet navigation';

	/// en: 'Swipe up or down to move by letter'
	String get alphabetScrollHint => 'Swipe up or down to move by letter';

	/// en: 'Row ${row} of ${rowCount}, column ${column} of ${columnCount}'
	String rowColumnPosition({required Object row, required Object rowCount, required Object column, required Object columnCount}) => 'Row ${row} of ${rowCount}, column ${column} of ${columnCount}';

	/// en: 'Row ${row} of ${rowCount}'
	String rowPosition({required Object row, required Object rowCount}) => 'Row ${row} of ${rowCount}';

	/// en: 'Play auto-scroll'
	String get autoScrollPlay => 'Play auto-scroll';

	/// en: 'Pause auto-scroll'
	String get autoScrollPause => 'Pause auto-scroll';

	/// en: 'H'
	String get hueShort => 'H';

	/// en: 'S'
	String get saturationShort => 'S';

	/// en: 'V'
	String get valueShort => 'V';
}

// Path: tooltips
class Translations$tooltips$en {
	Translations$tooltips$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Shuffle play'
	String get shufflePlay => 'Shuffle play';

	/// en: 'Play trailer'
	String get playTrailer => 'Play trailer';

	/// en: 'Mark as watched'
	String get markAsWatched => 'Mark as watched';

	/// en: 'Mark as unwatched'
	String get markAsUnwatched => 'Mark as unwatched';
}

// Path: audioTracks
class Translations$audioTracks$en {
	Translations$audioTracks$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Audio Track ${n}'
	String track({required Object n}) => 'Audio Track ${n}';
}

// Path: videoControls
class Translations$videoControls$en {
	Translations$videoControls$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Audio'
	String get audioLabel => 'Audio';

	/// en: 'Subtitles'
	String get subtitlesLabel => 'Subtitles';

	/// en: '+${amount}${unit}'
	String addTime({required Object amount, required Object unit}) => '+${amount}${unit}';

	/// en: 'Letterbox'
	String get letterbox => 'Letterbox';

	/// en: 'Fill screen'
	String get fillScreen => 'Fill screen';

	/// en: 'Stretch'
	String get stretch => 'Stretch';

	/// en: 'Lock rotation'
	String get lockRotation => 'Lock rotation';

	/// en: 'Unlock rotation'
	String get unlockRotation => 'Unlock rotation';

	/// en: 'Timer Active'
	String get timerActive => 'Timer Active';

	/// en: 'Playback will pause in ${duration}'
	String playbackWillPauseIn({required Object duration}) => 'Playback will pause in ${duration}';

	/// en: 'End of current video'
	String get sleepTimerEndOfVideo => 'End of current video';

	/// en: 'Stop at'
	String get sleepTimerStopAtHeader => 'Stop at';

	/// en: 'Timer'
	String get sleepTimerDurationHeader => 'Timer';

	/// en: 'Playback will pause at the end of this video'
	String get playbackWillPauseAtEnd => 'Playback will pause at the end of this video';

	/// en: 'Still watching?'
	String get stillWatching => 'Still watching?';

	/// en: 'Pausing in ${seconds}s'
	String pausingIn({required Object seconds}) => 'Pausing in ${seconds}s';

	/// en: 'Continue'
	String get continueWatching => 'Continue';

	/// en: 'Auto-Play Next'
	String get autoPlayNext => 'Auto-Play Next';

	/// en: 'Play Next'
	String get playNext => 'Play Next';

	/// en: 'Play'
	String get playButton => 'Play';

	/// en: 'Pause'
	String get pauseButton => 'Pause';

	/// en: 'Paused'
	String get playbackPaused => 'Paused';

	/// en: 'Playing'
	String get playbackResumed => 'Playing';

	/// en: 'Stream stalled'
	String get streamStalled => 'Stream stalled';

	/// en: 'Reconnecting…'
	String get liveReconnecting => 'Reconnecting…';

	/// en: 'Loading video'
	String get loadingVideo => 'Loading video';

	/// en: 'Show playback controls'
	String get showPlaybackControls => 'Show playback controls';

	/// en: 'Hide playback controls'
	String get hidePlaybackControls => 'Hide playback controls';

	/// en: 'Seek backward ${seconds} seconds'
	String seekBackwardButton({required Object seconds}) => 'Seek backward ${seconds} seconds';

	/// en: 'Seek forward ${seconds} seconds'
	String seekForwardButton({required Object seconds}) => 'Seek forward ${seconds} seconds';

	/// en: 'Previous episode'
	String get previousButton => 'Previous episode';

	/// en: 'Next episode'
	String get nextButton => 'Next episode';

	/// en: 'Previous chapter'
	String get previousChapterButton => 'Previous chapter';

	/// en: 'Next chapter'
	String get nextChapterButton => 'Next chapter';

	/// en: 'Mute'
	String get muteButton => 'Mute';

	/// en: 'Unmute'
	String get unmuteButton => 'Unmute';

	/// en: 'Playback Settings'
	String get settingsButton => 'Playback Settings';

	/// en: 'Audio & Subtitles'
	String get tracksButton => 'Audio & Subtitles';

	/// en: 'Chapters'
	String get chaptersButton => 'Chapters';

	/// en: 'Version & Quality'
	String get versionQualityButton => 'Version & Quality';

	/// en: 'Version'
	String get versionColumnHeader => 'Version';

	/// en: 'Quality'
	String get qualityColumnHeader => 'Quality';

	/// en: 'Original'
	String get qualityOriginal => 'Original';

	/// en: '${resolution}p ${bitrate} Mbps'
	String qualityPresetLabel({required Object resolution, required Object bitrate}) => '${resolution}p ${bitrate} Mbps';

	/// en: 'Transcoding unavailable — playing original quality'
	String get transcodeUnavailableFallback => 'Transcoding unavailable — playing original quality';

	/// en: 'Selected subtitles could not be loaded — continuing without subtitles'
	String get subtitleUnavailableFallback => 'Selected subtitles could not be loaded — continuing without subtitles';

	/// en: 'Picture-in-Picture mode'
	String get pipButton => 'Picture-in-Picture mode';

	/// en: 'Aspect ratio'
	String get aspectRatioButton => 'Aspect ratio';

	/// en: 'Ambient lighting'
	String get ambientLighting => 'Ambient lighting';

	/// en: 'Enter fullscreen'
	String get fullscreenButton => 'Enter fullscreen';

	/// en: 'Exit fullscreen'
	String get exitFullscreenButton => 'Exit fullscreen';

	/// en: 'Always on top'
	String get alwaysOnTopButton => 'Always on top';

	/// en: 'Rotation lock'
	String get rotationLockButton => 'Rotation lock';

	/// en: 'Lock screen'
	String get lockScreen => 'Lock screen';

	/// en: 'Screen lock'
	String get screenLockButton => 'Screen lock';

	/// en: 'Video timeline'
	String get timelineSlider => 'Video timeline';

	/// en: 'Volume level'
	String get volumeSlider => 'Volume level';

	/// en: 'Ends at ${time}'
	String endsAt({required Object time}) => 'Ends at ${time}';

	/// en: 'Playing in Picture-in-Picture'
	String get pipActive => 'Playing in Picture-in-Picture';

	/// en: 'Picture-in-picture failed to start'
	String get pipFailed => 'Picture-in-picture failed to start';

	/// en: 'Screenshot saved'
	String get screenshotSaved => 'Screenshot saved';

	/// en: 'Couldn't take a screenshot'
	String get screenshotFailed => 'Couldn\'t take a screenshot';

	/// en: 'Zoom ${percent}%'
	String zoomPercent({required Object percent}) => 'Zoom ${percent}%';

	/// en: 'Volume ${percent}%'
	String volumePercent({required Object percent}) => 'Volume ${percent}%';

	late final Translations$videoControls$pipErrors$en pipErrors = Translations$videoControls$pipErrors$en.internal(_root);

	/// en: 'Chapters'
	String get chapters => 'Chapters';

	/// en: 'No chapters available'
	String get noChaptersAvailable => 'No chapters available';

	/// en: 'Queue'
	String get queue => 'Queue';

	/// en: 'No items in queue'
	String get noQueueItems => 'No items in queue';

	/// en: 'No audio devices available'
	String get noAudioDevicesAvailable => 'No audio devices available';

	/// en: 'Search Subtitles'
	String get searchSubtitles => 'Search Subtitles';

	/// en: 'Language'
	String get language => 'Language';

	/// en: 'No subtitles found'
	String get noSubtitlesFound => 'No subtitles found';

	/// en: 'Subtitle downloaded'
	String get subtitleDownloaded => 'Subtitle downloaded';

	/// en: 'Subtitle downloaded, but it could not be selected'
	String get subtitleDownloadedNotApplied => 'Subtitle downloaded, but it could not be selected';

	/// en: 'Failed to download subtitle'
	String get subtitleDownloadFailed => 'Failed to download subtitle';

	/// en: 'Search languages...'
	String get searchLanguages => 'Search languages...';

	/// en: 'Skip Intro'
	String get skipIntro => 'Skip Intro';

	/// en: 'Skip Credits'
	String get skipCredits => 'Skip Credits';

	/// en: 'Next Episode'
	String get nextEpisode => 'Next Episode';

	/// en: 'Track ${n}'
	String subtitleTrack({required Object n}) => 'Track ${n}';

	/// en: 'Subtitle ${name}'
	String subtitleFile({required Object name}) => 'Subtitle ${name}';

	/// en: '${label} (Forced)'
	String forcedTrack({required Object label}) => '${label} (Forced)';

	/// en: 'Subtitles: Off'
	String get osdSubtitlesOff => 'Subtitles: Off';

	/// en: 'Subtitles: ${track}'
	String osdSubtitles({required Object track}) => 'Subtitles: ${track}';

	/// en: 'Audio: ${track}'
	String osdAudio({required Object track}) => 'Audio: ${track}';

	/// en: 'Tap to unlock'
	String get tapToUnlock => 'Tap to unlock';

	/// en: 'Tap again to unlock'
	String get tapAgainToUnlock => 'Tap again to unlock';

	/// en: 'The subtitle didn't appear in time. The download may have failed'
	String get subtitleDownloadTimedOut => 'The subtitle didn\'t appear in time. The download may have failed';
}

// Path: stereo3d
class Translations$stereo3d$en {
	Translations$stereo3d$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '3D'
	String get title => '3D';

	/// en: '3D'
	String get button => '3D';

	/// en: '3D settings'
	String get buttonTooltip => '3D settings';

	/// en: 'Layout'
	String get layout => 'Layout';

	/// en: '2D'
	String get layout2d => '2D';

	/// en: 'Side by side'
	String get layoutSbs => 'Side by side';

	/// en: 'Over-under'
	String get layoutOu => 'Over-under';

	/// en: 'VR180'
	String get layoutVr180 => 'VR180';

	/// en: 'VR360'
	String get layoutVr360 => 'VR360';

	/// en: 'Auto (detect)'
	String get layoutAuto => 'Auto (detect)';

	/// en: 'Packing'
	String get packing => 'Packing';

	/// en: 'Half'
	String get packingHalf => 'Half';

	/// en: 'Full'
	String get packingFull => 'Full';

	/// en: 'Swap eyes'
	String get swapEyes => 'Swap eyes';

	/// en: 'Fix depth that looks inside-out — near things far away.'
	String get swapEyesDescription => 'Fix depth that looks inside-out — near things far away.';

	/// en: 'Remember 2D for this title'
	String get remember2dForTitle => 'Remember 2D for this title';

	/// en: 'Saves 2D (left eye) for this title, for the next time it plays. The picture playing now stays as it is.'
	String get remember2dForTitleDescription => 'Saves 2D (left eye) for this title, for the next time it plays. The picture playing now stays as it is.';

	/// en: 'Watch in VR'
	String get watchInVr => 'Watch in VR';

	/// en: 'Screen size'
	String get screenSize => 'Screen size';

	/// en: 'Screen distance'
	String get screenDistance => 'Screen distance';

	/// en: 'Screen curvature'
	String get screenCurvature => 'Screen curvature';

	/// en: '3D depth'
	String get depth => '3D depth';

	/// en: 'Recenter screen'
	String get recenter => 'Recenter screen';

	/// en: 'Room brightness'
	String get passthroughBrightness => 'Room brightness';

	/// en: 'How bright the real room looks through the headset.'
	String get passthroughBrightnessDescription => 'How bright the real room looks through the headset.';

	/// en: 'Remember for this title'
	String get rememberForTitle => 'Remember for this title';

	/// en: 'Reset to auto-detect'
	String get resetToAutoDetect => 'Reset to auto-detect';

	/// en: 'Subtitle depth'
	String get subtitleDepth => 'Subtitle depth';

	/// en: 'Below screen'
	String get subtitleDepthBelow => 'Below screen';

	/// en: 'On screen'
	String get subtitleDepthOnScreen => 'On screen';

	/// en: 'Follow view'
	String get subtitleDepthFollow => 'Follow view';

	/// en: 'Screen lock'
	String get screenLock => 'Screen lock';

	/// en: 'Fixed in the room'
	String get screenLockWorld => 'Fixed in the room';

	/// en: 'Follows your head'
	String get screenLockHead => 'Follows your head';

	/// en: 'Screen preset'
	String get screenPreset => 'Screen preset';

	/// en: 'TV'
	String get screenPresetTv => 'TV';

	/// en: 'Cinema'
	String get screenPresetCinema => 'Cinema';

	/// en: 'Custom'
	String get screenPresetCustom => 'Custom';

	/// en: 'Refresh rate'
	String get refreshRate => 'Refresh rate';

	/// en: 'Foveated rendering'
	String get foveatedRendering => 'Foveated rendering';

	/// en: 'Render the edges of your view at lower resolution to save battery and heat. Turn it off if the edges look blurry.'
	String get foveatedRenderingDescription => 'Render the edges of your view at lower resolution to save battery and heat. Turn it off if the edges look blurry.';

	/// en: 'Dynamic resolution'
	String get dynamicResolution => 'Dynamic resolution';

	/// en: 'Lower the render resolution briefly to hold the frame rate.'
	String get dynamicResolutionDescription => 'Lower the render resolution briefly to hold the frame rate.';

	/// en: 'Spatial audio'
	String get spatialAudio => 'Spatial audio';

	/// en: 'Sound comes from where the screen is.'
	String get spatialAudioDescription => 'Sound comes from where the screen is.';

	/// en: 'Hand tracking'
	String get handTracking => 'Hand tracking';

	/// en: 'Pinch to play or pause, grab the screen to move it.'
	String get handTrackingDescription => 'Pinch to play or pause, grab the screen to move it.';

	/// en: 'Controls over the movie'
	String get cooperativeOverlay => 'Controls over the movie';

	/// en: 'Show the controls panel floating over the VR scene instead of leaving VR to change a setting.'
	String get cooperativeOverlayDescription => 'Show the controls panel floating over the VR scene instead of leaving VR to change a setting.';

	/// en: 'Dim the room while playing'
	String get autoDim => 'Dim the room while playing';

	/// en: 'The room darkens while a movie plays so the screen pops; it brightens when the controls open.'
	String get autoDimDescription => 'The room darkens while a movie plays so the screen pops; it brightens when the controls open.';

	/// en: 'Playback speed'
	String get playbackSpeed => 'Playback speed';

	/// en: 'Chapters'
	String get chapters => 'Chapters';

	/// en: 'Sleep timer'
	String get sleepTimer => 'Sleep timer';

	/// en: 'Needs a headset — these settings only work on a Quest.'
	String get needsHeadset => 'Needs a headset — these settings only work on a Quest.';

	/// en: 'External subtitles'
	String get externalSubtitles => 'External subtitles';

	/// en: 'Load a subtitle file (SRT or ASS) for this video.'
	String get externalSubtitlesDescription => 'Load a subtitle file (SRT or ASS) for this video.';

	/// en: 'Couldn't start the VR player. Make sure you're on a Quest headset.'
	String get vrUnavailable => 'Couldn\'t start the VR player. Make sure you\'re on a Quest headset.';

	/// en: 'Couldn't start VR: the headset's display couldn't be opened. Try closing other apps and starting again.'
	String get vrFailedEgl => 'Couldn\'t start VR: the headset\'s display couldn\'t be opened. Try closing other apps and starting again.';

	/// en: 'Couldn't start VR: the headset's VR system didn't answer. Try restarting the headset.'
	String get vrFailedOpenxr => 'Couldn\'t start VR: the headset\'s VR system didn\'t answer. Try restarting the headset.';

	/// en: 'Couldn't start VR: the headset's controllers couldn't be set up.'
	String get vrFailedActions => 'Couldn\'t start VR: the headset\'s controllers couldn\'t be set up.';

	/// en: 'Couldn't start VR: the video couldn't be opened in VR. Try playing it in 2D first.'
	String get vrFailedMpv => 'Couldn\'t start VR: the video couldn\'t be opened in VR. Try playing it in 2D first.';

	/// en: 'Couldn't start VR: the headset's graphics couldn't be set up.'
	String get vrFailedGl => 'Couldn\'t start VR: the headset\'s graphics couldn\'t be set up.';

	/// en: 'Couldn't start VR: the VR player is missing from this install. Reinstall the app.'
	String get vrFailedLibraryMissing => 'Couldn\'t start VR: the VR player is missing from this install. Reinstall the app.';

	/// en: 'Couldn't start VR: the video link was missing.'
	String get vrFailedInvalidRequest => 'Couldn\'t start VR: the video link was missing.';

	/// en: 'A VR session is already running. Close it before starting another.'
	String get vrFailedAlreadyRunning => 'A VR session is already running. Close it before starting another.';

	/// en: 'Couldn't start the VR player. Try again.'
	String get vrFailedStart => 'Couldn\'t start the VR player. Try again.';

	/// en: 'View recentred'
	String get recentered => 'View recentred';

	/// en: 'Not watching in VR right now'
	String get notInVr => 'Not watching in VR right now';
}

// Path: messages
class Translations$messages$en {
	Translations$messages$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Marked as watched'
	String get markedAsWatched => 'Marked as watched';

	/// en: 'Marked as unwatched'
	String get markedAsUnwatched => 'Marked as unwatched';

	/// en: 'Marked as watched (will sync when online)'
	String get markedAsWatchedOffline => 'Marked as watched (will sync when online)';

	/// en: 'Marked as unwatched (will sync when online)'
	String get markedAsUnwatchedOffline => 'Marked as unwatched (will sync when online)';

	/// en: 'Auto-removed: ${title}'
	String autoRemovedWatchedDownload({required Object title}) => 'Auto-removed: ${title}';

	/// en: '(one) {Auto-removed ${n} watched download} (other) {Auto-removed ${n} watched downloads}'
	String autoRemovedWatchedDownloads({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Auto-removed ${n} watched download',
		other: 'Auto-removed ${n} watched downloads',
	);

	/// en: 'Removed from Continue Watching'
	String get removedFromContinueWatching => 'Removed from Continue Watching';

	/// en: 'Error: ${error}'
	String errorLoading({required Object error}) => 'Error: ${error}';

	/// en: 'Some media servers could not be searched. Showing available results.'
	String get searchPartialResults => 'Some media servers could not be searched. Showing available results.';

	/// en: 'The stream was interrupted. Press play or seek to retry.'
	String get streamInterrupted => 'The stream was interrupted. Press play or seek to retry.';

	/// en: 'The live stream was interrupted. Press play to retry.'
	String get liveStreamInterrupted => 'The live stream was interrupted. Press play to retry.';

	/// en: 'File information not available'
	String get fileInfoNotAvailable => 'File information not available';

	/// en: 'Sign in to the media server again to play this item.'
	String get playbackAuthenticationRequired => 'Sign in to the media server again to play this item.';

	/// en: 'The media server is unavailable. Try again later.'
	String get playbackServerUnavailable => 'The media server is unavailable. Try again later.';

	/// en: 'The server returned invalid playback information.'
	String get playbackDataInvalid => 'The server returned invalid playback information.';

	/// en: 'Playback was canceled.'
	String get playbackCancelled => 'Playback was canceled.';

	/// en: 'Playback could not be started.'
	String get playbackFailed => 'Playback could not be started.';

	/// en: 'Playback could not be started: ${error}'
	String playbackFailedDetail({required Object error}) => 'Playback could not be started: ${error}';

	/// en: 'Playback could not be started. The tunnel was on but the stream did not load — check the tunnel is still connected and try again.'
	String get playbackFailedViaTunnel => 'Playback could not be started. The tunnel was on but the stream did not load — check the tunnel is still connected and try again.';

	/// en: 'The audio output stopped responding. Check the TV or receiver's audio connection; if other apps have no sound either, restart the device.'
	String get audioOutputFailed => 'The audio output stopped responding. Check the TV or receiver\'s audio connection; if other apps have no sound either, restart the device.';

	/// en: 'This content is no longer available.'
	String get mediaUnavailable => 'This content is no longer available.';

	/// en: 'Error loading file info: ${error}'
	String errorLoadingFileInfo({required Object error}) => 'Error loading file info: ${error}';

	/// en: 'Error loading series'
	String get errorLoadingSeries => 'Error loading series';

	/// en: 'Music playback is not yet supported'
	String get musicNotSupported => 'Music playback is not yet supported';

	/// en: 'No description available'
	String get noDescriptionAvailable => 'No description available';

	/// en: 'No profiles available'
	String get noProfilesAvailable => 'No profiles available';

	/// en: 'Contact your server administrator to add profiles'
	String get contactAdminForProfiles => 'Contact your server administrator to add profiles';

	/// en: 'Unable to determine library section for this item'
	String get unableToDetermineLibrarySection => 'Unable to determine library section for this item';

	/// en: 'Logs cleared'
	String get logsCleared => 'Logs cleared';

	/// en: 'Logs copied to clipboard'
	String get logsCopied => 'Logs copied to clipboard';

	/// en: 'No logs available'
	String get noLogsAvailable => 'No logs available';

	/// en: 'Scanning "${title}"...'
	String libraryScanning({required Object title}) => 'Scanning "${title}"...';

	/// en: 'Library scan started for "${title}"'
	String libraryScanStarted({required Object title}) => 'Library scan started for "${title}"';

	/// en: 'Failed to scan library: ${error}'
	String libraryScanFailed({required Object error}) => 'Failed to scan library: ${error}';

	/// en: 'Refreshing metadata for "${title}"...'
	String metadataRefreshing({required Object title}) => 'Refreshing metadata for "${title}"...';

	/// en: 'Metadata refresh started for "${title}"'
	String metadataRefreshStarted({required Object title}) => 'Metadata refresh started for "${title}"';

	/// en: 'Failed to refresh metadata: ${error}'
	String metadataRefreshFailed({required Object error}) => 'Failed to refresh metadata: ${error}';

	/// en: 'Are you sure you want to log out? This deletes everything in the app: every connection (including IPTV), every profile, and all settings. To sign out of just one Plex account, use the Sign out entry for that account in this menu instead.'
	String get logoutConfirm => 'Are you sure you want to log out? This deletes everything in the app: every connection (including IPTV), every profile, and all settings. To sign out of just one Plex account, use the Sign out entry for that account in this menu instead.';

	/// en: 'No seasons found'
	String get noSeasonsFound => 'No seasons found';

	/// en: 'Couldn't load seasons'
	String get seasonsLoadFailed => 'Couldn\'t load seasons';

	/// en: 'No episodes found in first season'
	String get noEpisodesFound => 'No episodes found in first season';

	/// en: 'No episodes found'
	String get noEpisodesFoundGeneral => 'No episodes found';

	/// en: 'Couldn't load episodes'
	String get episodesLoadFailed => 'Couldn\'t load episodes';

	/// en: 'No results found'
	String get noResultsFound => 'No results found';

	/// en: 'Sleep timer set for ${label}'
	String sleepTimerSet({required Object label}) => 'Sleep timer set for ${label}';

	/// en: 'No items available'
	String get noItemsAvailable => 'No items available';

	/// en: 'Failed to create a play queue — no items'
	String get failedToCreatePlayQueueNoItems => 'Failed to create a play queue — no items';

	/// en: 'Failed to ${action}: ${error}'
	String failedPlayback({required Object action, required Object error}) => 'Failed to ${action}: ${error}';

	/// en: 'Switching to compatible player...'
	String get switchingToCompatiblePlayer => 'Switching to compatible player...';

	/// en: 'Playback failed'
	String get serverLimitTitle => 'Playback failed';

	/// en: 'Server error (HTTP 500). A bandwidth/transcoding limit likely rejected this session. Ask the owner to adjust it.'
	String get serverLimitBody => 'Server error (HTTP 500). A bandwidth/transcoding limit likely rejected this session. Ask the owner to adjust it.';

	/// en: 'File unavailable'
	String get mediaUnreadableTitle => 'File unavailable';

	/// en: 'The server found this item but could not read its file (HTTP 404). The file was probably moved, deleted, or its storage is offline. Ask the server owner to check the file and rescan the library.'
	String get mediaUnreadableBody => 'The server found this item but could not read its file (HTTP 404). The file was probably moved, deleted, or its storage is offline. Ask the server owner to check the file and rescan the library.';

	/// en: 'Stream unavailable'
	String get serverBusyTitle => 'Stream unavailable';

	/// en: 'The server kept refusing to stream this file (HTTP 503). It may be restarting, busy, or the file's storage may be offline. Try again in a moment — if it keeps happening, ask the server owner to check the server and the file's storage.'
	String get serverBusyBody => 'The server kept refusing to stream this file (HTTP 503). It may be restarting, busy, or the file\'s storage may be offline. Try again in a moment — if it keeps happening, ask the server owner to check the server and the file\'s storage.';

	/// en: 'Playback not allowed'
	String get playbackNotAllowedTitle => 'Playback not allowed';

	/// en: 'The server refused to stream this item (HTTP 403). Your account may not have permission to play it, or the server may only allow playback on its local network.'
	String get playbackNotAllowedBody => 'The server refused to stream this item (HTTP 403). Your account may not have permission to play it, or the server may only allow playback on its local network.';

	/// en: 'Log submitted'
	String get logsUploaded => 'Log submitted';

	/// en: 'Couldn't submit the log'
	String get logsUploadFailed => 'Couldn\'t submit the log';

	/// en: 'Debug file saved'
	String get debugLogExported => 'Debug file saved';

	/// en: 'Failed to save debug file'
	String get debugLogExportFailed => 'Failed to save debug file';

	/// en: 'Subtitles are burned into this stream. Change them from the subtitle menu.'
	String get burnedSubtitlesUseMenu => 'Subtitles are burned into this stream. Change them from the subtitle menu.';

	/// en: 'No video URL available'
	String get noVideoUrl => 'No video URL available';

	/// en: 'The server returned no playable media sources'
	String get playbackNoMediaSources => 'The server returned no playable media sources';

	/// en: 'Playback was started before its data was ready'
	String get playbackDataNotPrepared => 'Playback was started before its data was ready';

	/// en: 'Stream selection is not available for this source'
	String get streamSelectionUnavailable => 'Stream selection is not available for this source';

	/// en: 'Could not apply the selected streams'
	String get streamSelectionFailed => 'Could not apply the selected streams';

	/// en: 'This track choice applies to the current playback only.'
	String get trackSelectionNotRemembered => 'This track choice applies to the current playback only.';

	/// en: 'No server is available for the active profile'
	String get serverUnavailableForProfile => 'No server is available for the active profile';

	/// en: 'Auto-dump path copied'
	String get autoDumpPathCopied => 'Auto-dump path copied';

	/// en: 'Could not share the auto-dump'
	String get autoDumpShareFailed => 'Could not share the auto-dump';

	/// en: 'GitHub issue'
	String get githubIssue => 'GitHub issue';

	/// en: 'Log submit isn't set up in this build yet.'
	String get logSubmitNotConfigured => 'Log submit isn\'t set up in this build yet.';

	/// en: 'Try transcoding'
	String get serverLimitTranscode => 'Try transcoding';
}

// Path: subtitlingStyling
class Translations$subtitlingStyling$en {
	Translations$subtitlingStyling$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Text'
	String get text => 'Text';

	/// en: 'Border'
	String get border => 'Border';

	/// en: 'Background'
	String get background => 'Background';

	/// en: 'Font Size'
	String get fontSize => 'Font Size';

	/// en: 'Text Color'
	String get textColor => 'Text Color';

	/// en: 'Border Size'
	String get borderSize => 'Border Size';

	/// en: 'Border Color'
	String get borderColor => 'Border Color';

	/// en: 'Background Opacity'
	String get backgroundOpacity => 'Background Opacity';

	/// en: 'Background Color'
	String get backgroundColor => 'Background Color';

	/// en: 'Position'
	String get position => 'Position';

	/// en: 'ASS Override'
	String get assOverride => 'ASS Override';

	/// en: 'Scale'
	String get overrideScale => 'Scale';

	/// en: 'Force'
	String get overrideForce => 'Force';

	/// en: 'Remove styling'
	String get overrideStrip => 'Remove styling';

	/// en: 'Top'
	String get positionTop => 'Top';

	/// en: 'Bottom'
	String get positionBottom => 'Bottom';

	/// en: 'Use margins'
	String get useMargins => 'Use margins';

	/// en: 'Allow text subtitles in the space outside the video. Styled subtitles may keep their original placement.'
	String get useMarginsDescription => 'Allow text subtitles in the space outside the video. Styled subtitles may keep their original placement.';

	/// en: 'Anchor to Screen'
	String get anchorToScreen => 'Anchor to Screen';

	/// en: 'Show text subtitles in the black bars below widescreen video'
	String get anchorToScreenDescription => 'Show text subtitles in the black bars below widescreen video';

	/// en: 'Bold'
	String get bold => 'Bold';

	/// en: 'Italic'
	String get italic => 'Italic';

	/// en: 'Render Resolution'
	String get renderResolution => 'Render Resolution';

	/// en: 'Screen resolution'
	String get renderResolutionScreen => 'Screen resolution';

	/// en: 'Video resolution'
	String get renderResolutionVideo => 'Video resolution';
}

// Path: mpvConfig
class Translations$mpvConfig$en {
	Translations$mpvConfig$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'mpv.conf'
	String get title => 'mpv.conf';

	/// en: 'Advanced video player settings'
	String get description => 'Advanced video player settings';

	/// en: 'Presets'
	String get presets => 'Presets';

	/// en: 'No saved presets'
	String get noPresets => 'No saved presets';

	/// en: 'Save as Preset...'
	String get saveAsPreset => 'Save as Preset...';

	/// en: 'Preset Name'
	String get presetName => 'Preset Name';

	/// en: 'Enter a name for this preset'
	String get presetNameHint => 'Enter a name for this preset';

	/// en: 'Load'
	String get loadPreset => 'Load';

	/// en: 'Delete'
	String get deletePreset => 'Delete';

	/// en: 'Preset saved'
	String get presetSaved => 'Preset saved';

	/// en: 'Preset loaded'
	String get presetLoaded => 'Preset loaded';

	/// en: 'Preset deleted'
	String get presetDeleted => 'Preset deleted';

	/// en: 'Are you sure you want to delete this preset?'
	String get confirmDeletePreset => 'Are you sure you want to delete this preset?';

	/// en: 'gpu-api=vulkan hwdec=auto # comment'
	String get configPlaceholder => 'gpu-api=vulkan\nhwdec=auto\n# comment';

	/// en: 'option=value'
	String get lineHint => 'option=value';

	/// en: 'Add line'
	String get addLine => 'Add line';

	/// en: 'Remove line'
	String get removeLine => 'Remove line';

	/// en: 'vo, gpu-context and gpu-api are ignored on Linux: embedded video always renders through vo=libmpv on the video plane, and gpu-next (which compute shaders like ArtCNN need) cannot run embedded.'
	String get embeddedVoHint => 'vo, gpu-context and gpu-api are ignored on Linux: embedded video always renders through vo=libmpv on the video plane, and gpu-next (which compute shaders like ArtCNN need) cannot run embedded.';
}

// Path: dialog
class Translations$dialog$en {
	Translations$dialog$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Confirm Action'
	String get confirmAction => 'Confirm Action';
}

// Path: profiles
class Translations$profiles$en {
	Translations$profiles$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Add PlenTV profile'
	String get addPlezTVProfile => 'Add PlenTV profile';

	/// en: 'Switching profile…'
	String get switchingProfile => 'Switching profile…';

	/// en: 'Delete this profile?'
	String get deleteThisProfileTitle => 'Delete this profile?';

	/// en: 'Remove ${displayName}. Connections aren't affected.'
	String deleteThisProfileMessage({required Object displayName}) => 'Remove ${displayName}. Connections aren\'t affected.';

	/// en: 'Active'
	String get active => 'Active';

	/// en: 'Manage'
	String get manage => 'Manage';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Sign out'
	String get signOut => 'Sign out';

	/// en: 'Sign out of Plex?'
	String get signOutPlexTitle => 'Sign out of Plex?';

	/// en: 'Remove ${displayName} and all Plex Home users? Sign back in anytime.'
	String signOutPlexMessage({required Object displayName}) => 'Remove ${displayName} and all Plex Home users? Sign back in anytime.';

	/// en: 'Also delete downloads'
	String get signOutPlexDeleteDownloads => 'Also delete downloads';

	/// en: 'Otherwise they stay on this device and come back when you sign back in to this account.'
	String get signOutPlexDeleteDownloadsDescription => 'Otherwise they stay on this device and come back when you sign back in to this account.';

	/// en: 'Sign out of ${displayName}'
	String signOutPlexAccount({required Object displayName}) => 'Sign out of ${displayName}';

	/// en: 'Signed out of Plex.'
	String get signedOutPlex => 'Signed out of Plex.';

	/// en: 'Sign out failed.'
	String get signOutFailed => 'Sign out failed.';

	/// en: 'Profiles'
	String get sectionTitle => 'Profiles';

	/// en: 'Add profiles to mix managed users and local identities'
	String get summarySingle => 'Add profiles to mix managed users and local identities';

	/// en: '${count} profiles · active: ${activeName}'
	String summaryMultipleWithActive({required Object count, required Object activeName}) => '${count} profiles · active: ${activeName}';

	/// en: '${count} profiles'
	String summaryMultiple({required Object count}) => '${count} profiles';

	/// en: 'Remove connection?'
	String get removeConnectionTitle => 'Remove connection?';

	/// en: 'Remove ${displayName}'s access to ${connectionLabel}. Other profiles keep it.'
	String removeConnectionMessage({required Object displayName, required Object connectionLabel}) => 'Remove ${displayName}\'s access to ${connectionLabel}. Other profiles keep it.';

	/// en: 'Delete profile?'
	String get deleteProfileTitle => 'Delete profile?';

	/// en: 'Remove ${displayName} and its connections. Servers stay available.'
	String deleteProfileMessage({required Object displayName}) => 'Remove ${displayName} and its connections. Servers stay available.';

	/// en: 'Profile name'
	String get profileNameLabel => 'Profile name';

	/// en: 'PIN protection'
	String get pinProtectionLabel => 'PIN protection';

	/// en: 'PIN managed by Plex. Edit on plex.tv.'
	String get pinManagedByPlex => 'PIN managed by Plex. Edit on plex.tv.';

	/// en: 'No PIN set. To require one, edit the home user on plex.tv.'
	String get noPinSetEditOnPlex => 'No PIN set. To require one, edit the home user on plex.tv.';

	/// en: 'Set PIN'
	String get setPin => 'Set PIN';

	/// en: 'Set PIN'
	String get setPinTitle => 'Set PIN';

	/// en: 'Confirm PIN'
	String get confirmPinTitle => 'Confirm PIN';

	/// en: 'PIN set'
	String get pinSet => 'PIN set';

	/// en: 'Change'
	String get changePin => 'Change';

	/// en: 'Remove'
	String get removePin => 'Remove';

	/// en: 'Remove the PIN?'
	String get removePinTitle => 'Remove the PIN?';

	/// en: 'Anyone will be able to open this profile without a PIN.'
	String get removePinMessage => 'Anyone will be able to open this profile without a PIN.';

	/// en: 'Connections'
	String get connectionsLabel => 'Connections';

	/// en: 'Add'
	String get add => 'Add';

	/// en: 'Delete profile'
	String get deleteProfileButton => 'Delete profile';

	/// en: 'No connections — add one to use this profile.'
	String get noConnectionsHint => 'No connections — add one to use this profile.';

	/// en: 'No connections'
	String get noConnections => 'No connections';

	/// en: 'Plex Home account'
	String get plexHomeAccount => 'Plex Home account';

	/// en: 'Plex account: ${account}'
	String plexAccountChip({required Object account}) => 'Plex account: ${account}';

	/// en: '${user} via ${account}'
	String plexAccountUserChip({required Object user, required Object account}) => '${user} via ${account}';

	/// en: 'Default'
	String get connectionDefault => 'Default';

	/// en: 'as ${displayName}'
	String connectionAs({required Object displayName}) => 'as ${displayName}';

	/// en: 'Make default'
	String get makeDefault => 'Make default';

	/// en: 'Remove'
	String get removeConnection => 'Remove';

	/// en: 'Profile renamed.'
	String get profileRenamed => 'Profile renamed.';

	/// en: 'Add to ${displayName}'
	String borrowAddTo({required Object displayName}) => 'Add to ${displayName}';

	/// en: 'Borrow another profile's connection. PIN-protected profiles require a PIN.'
	String get borrowExplain => 'Borrow another profile\'s connection. PIN-protected profiles require a PIN.';

	/// en: 'Nothing to borrow yet.'
	String get borrowEmpty => 'Nothing to borrow yet.';

	/// en: 'Connect Plex, Jellyfin, or Emby to another profile first.'
	String get borrowEmptySubtitle => 'Connect Plex, Jellyfin, or Emby to another profile first.';

	/// en: 'Available connections could not be loaded. Try again.'
	String get borrowLoadFailed => 'Available connections could not be loaded. Try again.';

	/// en: 'From ${displayName}'
	String borrowFromProfile({required Object displayName}) => 'From ${displayName}';

	/// en: 'Connection borrowed.'
	String get borrowConnectionBorrowed => 'Connection borrowed.';

	/// en: 'Failed to borrow connection.'
	String get borrowFailed => 'Failed to borrow connection.';

	/// en: 'IPTV connections can't be borrowed yet.'
	String get borrowIptvNotSupported => 'IPTV connections can\'t be borrowed yet.';

	/// en: 'Incorrect PIN.'
	String get incorrectPin => 'Incorrect PIN.';

	/// en: 'Incorrect PIN. Please try again.'
	String get incorrectPinTryAgain => 'Incorrect PIN. Please try again.';

	/// en: 'Source profile is missing its parent account.'
	String get sourceProfileMissingParentAccount => 'Source profile is missing its parent account.';

	/// en: 'Could not load your Plex Home users. Check your connection and try again.'
	String get failedToLoadHomeUsers => 'Could not load your Plex Home users. Check your connection and try again.';

	/// en: 'Failed to verify PIN.'
	String get failedToVerifyPin => 'Failed to verify PIN.';

	/// en: 'New profile'
	String get newProfile => 'New profile';

	/// en: 'e.g. Guests, Kids, Family Room'
	String get profileNameHint => 'e.g. Guests, Kids, Family Room';

	/// en: 'PIN protection (optional)'
	String get pinProtectionOptional => 'PIN protection (optional)';

	/// en: '4-digit PIN required to switch profiles.'
	String get pinExplain => '4-digit PIN required to switch profiles.';

	/// en: 'Continue'
	String get continueButton => 'Continue';

	/// en: 'PINs don't match'
	String get pinsDontMatch => 'PINs don\'t match';

	/// en: 'The Plex profile token resolved to an unexpected server'
	String get tokenIdentityMismatch => 'The Plex profile token resolved to an unexpected server';
}

// Path: connections
class Translations$connections$en {
	Translations$connections$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Connections'
	String get sectionTitle => 'Connections';

	/// en: 'Add connection'
	String get addConnection => 'Add connection';

	/// en: 'Sign in with Plex or connect a Jellyfin or Emby server'
	String get addConnectionSubtitleNoProfile => 'Sign in with Plex or connect a Jellyfin or Emby server';

	/// en: 'Add to ${displayName}: Plex, Jellyfin, Emby, or another profile connection'
	String addConnectionSubtitleScoped({required Object displayName}) => 'Add to ${displayName}: Plex, Jellyfin, Emby, or another profile connection';

	/// en: 'Session expired for ${name}'
	String sessionExpiredOne({required Object name}) => 'Session expired for ${name}';

	/// en: 'Session expired for ${count} servers'
	String sessionExpiredMany({required Object count}) => 'Session expired for ${count} servers';

	/// en: '${name} refused access for this account'
	String accessDeniedOne({required Object name}) => '${name} refused access for this account';

	/// en: '${count} servers refused access for this account'
	String accessDeniedMany({required Object count}) => '${count} servers refused access for this account';

	/// en: 'View refusals'
	String get accessDeniedViewRefusals => 'View refusals';

	/// en: 'The panel refused this account on this network. It works on mobile data — check Connection refusals in Settings to see what it said.'
	String get accessDeniedHint => 'The panel refused this account on this network. It works on mobile data — check Connection refusals in Settings to see what it said.';

	/// en: 'Sign in again'
	String get signInAgain => 'Sign in again';

	/// en: 'Edit ${product} connection'
	String editMediaBrowserTitle({required Object product}) => 'Edit ${product} connection';

	/// en: 'Add or remove URLs for ${serverName}. PlenTV will use the reachable URL with the lowest latency.'
	String editMediaBrowserIntro({required Object serverName}) => 'Add or remove URLs for ${serverName}. PlenTV will use the reachable URL with the lowest latency.';
}

// Path: accountPreferences
class Translations$accountPreferences$en {
	Translations$accountPreferences$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Account preferences'
	String get sectionTitle => 'Account preferences';

	/// en: 'Audio, subtitle and library options saved on ${account}'
	String hubSubtitleSingle({required Object account}) => 'Audio, subtitle and library options saved on ${account}';

	/// en: 'Audio, subtitle and library options saved on ${count} accounts'
	String hubSubtitleMultiple({required Object count}) => 'Audio, subtitle and library options saved on ${count} accounts';

	/// en: 'Every account stores its own preferences. Pick the one to edit.'
	String get pickAccount => 'Every account stores its own preferences. Pick the one to edit.';

	/// en: 'These options are saved on the account itself, so every app signed in to it uses them — including PlenTV on your other devices.'
	String get storedOnAccount => 'These options are saved on the account itself, so every app signed in to it uses them — including PlenTV on your other devices.';

	/// en: 'No accounts to configure'
	String get noAccounts => 'No accounts to configure';

	/// en: 'Sign in to Plex, or connect a Jellyfin or Emby server, and the preferences stored on that account show up here.'
	String get noAccountsHint => 'Sign in to Plex, or connect a Jellyfin or Emby server, and the preferences stored on that account show up here.';

	/// en: 'Can't reach this account'
	String get unavailable => 'Can\'t reach this account';

	/// en: 'Couldn't load these preferences'
	String get loadFailed => 'Couldn\'t load these preferences';

	/// en: 'No preference'
	String get noPreference => 'No preference';

	/// en: 'Not set'
	String get notSet => 'Not set';

	late final Translations$accountPreferences$groups$en groups = Translations$accountPreferences$groups$en.internal(_root);

	/// en: 'Preferred audio language'
	String get preferredAudioLanguage => 'Preferred audio language';

	/// en: 'Choose audio by language'
	String get autoSelectAudio => 'Choose audio by language';

	/// en: 'Off keeps whatever audio track the file marks as default.'
	String get autoSelectAudioDescription => 'Off keeps whatever audio track the file marks as default.';

	/// en: 'Preferred subtitle language'
	String get preferredSubtitleLanguage => 'Preferred subtitle language';

	/// en: 'Turn subtitles on'
	String get subtitleMode => 'Turn subtitles on';

	late final Translations$accountPreferences$subtitleModes$en subtitleModes = Translations$accountPreferences$subtitleModes$en.internal(_root);

	/// en: 'SDH subtitles'
	String get subtitleAccessibility => 'SDH subtitles';

	late final Translations$accountPreferences$subtitleAccessibilityOptions$en subtitleAccessibilityOptions = Translations$accountPreferences$subtitleAccessibilityOptions$en.internal(_root);

	/// en: 'Forced subtitles'
	String get forcedSubtitles => 'Forced subtitles';

	late final Translations$accountPreferences$forcedSubtitleOptions$en forcedSubtitleOptions = Translations$accountPreferences$forcedSubtitleOptions$en.internal(_root);

	/// en: 'Show missing episodes'
	String get displayMissingEpisodes => 'Show missing episodes';

	/// en: 'List episodes the server knows about but has no file for.'
	String get displayMissingEpisodesDescription => 'List episodes the server knows about but has no file for.';

	/// en: 'Hide watched items in Latest'
	String get hidePlayedInLatest => 'Hide watched items in Latest';

	/// en: 'Leave items you have already watched out of the server's Latest rows.'
	String get hidePlayedInLatestDescription => 'Leave items you have already watched out of the server\'s Latest rows.';

	/// en: 'Show the Collections view'
	String get displayCollectionsView => 'Show the Collections view';

	/// en: 'Offer the server's Collections view alongside your libraries.'
	String get displayCollectionsViewDescription => 'Offer the server\'s Collections view alongside your libraries.';

	/// en: 'Keep rewatched shows in Next Up'
	String get rewatchingInNextUp => 'Keep rewatched shows in Next Up';

	/// en: 'Once you finish a show, start it again and Next Up follows the rewatch instead of dropping the show.'
	String get rewatchingInNextUpDescription => 'Once you finish a show, start it again and Next Up follows the rewatch instead of dropping the show.';

	/// en: 'Watched indicators'
	String get watchedIndicator => 'Watched indicators';

	late final Translations$accountPreferences$watchedIndicatorOptions$en watchedIndicatorOptions = Translations$accountPreferences$watchedIndicatorOptions$en.internal(_root);

	/// en: 'Ratings & reviews'
	String get mediaReviewsVisibility => 'Ratings & reviews';

	late final Translations$accountPreferences$mediaReviewsOptions$en mediaReviewsOptions = Translations$accountPreferences$mediaReviewsOptions$en.internal(_root);
}

// Path: discover
class Translations$discover$en {
	Translations$discover$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Discover'
	String get title => 'Discover';

	/// en: 'No content available'
	String get noContentAvailable => 'No content available';

	/// en: 'Add some media to your libraries'
	String get addMediaToLibraries => 'Add some media to your libraries';

	/// en: 'Continue Watching'
	String get continueWatching => 'Continue Watching';

	/// en: 'Continue Watching in ${library}'
	String continueWatchingIn({required Object library}) => 'Continue Watching in ${library}';

	/// en: 'Next Up'
	String get nextUp => 'Next Up';

	/// en: 'Next Up in ${library}'
	String nextUpIn({required Object library}) => 'Next Up in ${library}';

	/// en: 'Recently Added'
	String get recentlyAdded => 'Recently Added';

	/// en: 'Recently Added in ${library}'
	String recentlyAddedIn({required Object library}) => 'Recently Added in ${library}';

	/// en: 'Latest Albums in ${library}'
	String latestAlbumsIn({required Object library}) => 'Latest Albums in ${library}';

	/// en: 'Recently Played in ${library}'
	String recentlyPlayedIn({required Object library}) => 'Recently Played in ${library}';

	/// en: 'Most Played in ${library}'
	String mostPlayedIn({required Object library}) => 'Most Played in ${library}';

	/// en: 'S${season}E${episode}'
	String playEpisode({required Object season, required Object episode}) => 'S${season}E${episode}';

	/// en: 'Overview'
	String get overview => 'Overview';

	/// en: 'Cast'
	String get cast => 'Cast';

	/// en: 'Trailers & Extras'
	String get extras => 'Trailers & Extras';

	/// en: 'Studio'
	String get studio => 'Studio';

	/// en: 'Rating'
	String get rating => 'Rating';

	/// en: 'Director'
	String get director => 'Director';

	/// en: 'Directors'
	String get directors => 'Directors';

	/// en: 'Movie'
	String get movie => 'Movie';

	/// en: 'TV Show'
	String get tvShow => 'TV Show';

	/// en: '${minutes} min left'
	String minutesLeft({required Object minutes}) => '${minutes} min left';

	/// en: 'More Like This'
	String get moreLikeThis => 'More Like This';

	/// en: 'Select Version'
	String get selectVersion => 'Select Version';

	/// en: '(one) {${n} title} (other) {${n} titles}'
	String titleCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} title',
		other: '${n} titles',
	);

	late final Translations$discover$person$en person = Translations$discover$person$en.internal(_root);
}

// Path: emergencyDebugLogSaver
class Translations$emergencyDebugLogSaver$en {
	Translations$emergencyDebugLogSaver$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Emergency Debug Log Saver'
	String get title => 'Emergency Debug Log Saver';

	/// en: 'PlenTV has crashed several times. You can save an emergency debug log and send it to us, or continue starting up as usual.'
	String get body => 'PlenTV has crashed several times. You can save an emergency debug log and send it to us, or continue starting up as usual.';

	/// en: 'Save debug log'
	String get saveDebugLog => 'Save debug log';

	/// en: 'Continue startup'
	String get continueStartup => 'Continue startup';

	/// en: 'Continue without IPTV'
	String get continueWithoutIptv => 'Continue without IPTV';

	/// en: 'Save in the app folder'
	String get saveInAppFolder => 'Save in the app folder';

	/// en: 'No special permission is needed — choose where to save the file, or save it in the app folder.'
	String get noPermissionNeeded => 'No special permission is needed — choose where to save the file, or save it in the app folder.';

	/// en: 'Saved to:'
	String get savedTo => 'Saved to:';

	/// en: 'Restart PlenTV'
	String get restartPlezTv => 'Restart PlenTV';

	/// en: 'Could not save the debug log — try saving it in the app folder instead.'
	String get saveFailed => 'Could not save the debug log — try saving it in the app folder instead.';

	/// en: 'Submit debug log to GitHub'
	String get submitDebugLog => 'Submit debug log to GitHub';

	/// en: 'Couldn't submit the log — check your connection and try again, or save it instead.'
	String get submitDebugLogFailed => 'Couldn\'t submit the log — check your connection and try again, or save it instead.';

	/// en: 'Log submitted to GitHub:'
	String get submitDebugLogSubmitted => 'Log submitted to GitHub:';
}

// Path: errors
class Translations$errors$en {
	Translations$errors$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Search failed: ${error}'
	String searchFailed({required Object error}) => 'Search failed: ${error}';

	/// en: 'Search could not reach any media server.'
	String get searchUnavailable => 'Search could not reach any media server.';

	/// en: 'Connection timeout while loading ${context}'
	String connectionTimeout({required Object context}) => 'Connection timeout while loading ${context}';

	/// en: 'Unable to connect to media server'
	String get connectionFailed => 'Unable to connect to media server';

	/// en: 'Unable to load ${context}. Please try again.'
	String unableToLoad({required Object context}) => 'Unable to load ${context}. Please try again.';

	/// en: 'No client available'
	String get noClientAvailable => 'No client available';

	/// en: 'Please enter a token'
	String get pleaseEnterToken => 'Please enter a token';

	/// en: 'Invalid token'
	String get invalidToken => 'Invalid token';

	/// en: 'Failed to verify token: ${error}'
	String failedToVerifyToken({required Object error}) => 'Failed to verify token: ${error}';

	/// en: 'Failed to switch to ${displayName}'
	String failedToSwitchProfile({required Object displayName}) => 'Failed to switch to ${displayName}';

	/// en: 'Failed to delete ${displayName}'
	String failedToDeleteProfile({required Object displayName}) => 'Failed to delete ${displayName}';

	/// en: 'Couldn't update rating'
	String get failedToRate => 'Couldn\'t update rating';

	/// en: 'the connection timed out'
	String get reasonTimedOut => 'the connection timed out';

	/// en: 'the server could not be reached'
	String get reasonUnreachable => 'the server could not be reached';

	/// en: 'the server refused the request'
	String get reasonRefused => 'the server refused the request';

	/// en: 'the item is no longer on the server'
	String get reasonNotFound => 'the item is no longer on the server';

	/// en: 'the server reported an error'
	String get reasonServerError => 'the server reported an error';

	/// en: 'the request was cancelled'
	String get reasonCancelled => 'the request was cancelled';

	/// en: 'an unexpected error occurred'
	String get reasonUnexpected => 'an unexpected error occurred';
}

// Path: libraries
class Translations$libraries$en {
	Translations$libraries$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Libraries'
	String get title => 'Libraries';

	/// en: 'Library'
	String get fallbackTitle => 'Library';

	/// en: 'Scan Library Files'
	String get scanLibraryFiles => 'Scan Library Files';

	/// en: 'Scan Library'
	String get scanLibrary => 'Scan Library';

	/// en: 'Analyze'
	String get analyze => 'Analyze';

	/// en: 'Analyze Library'
	String get analyzeLibrary => 'Analyze Library';

	/// en: 'Refresh Metadata'
	String get refreshMetadata => 'Refresh Metadata';

	/// en: 'Empty Trash'
	String get emptyTrash => 'Empty Trash';

	/// en: 'Emptying trash for "${title}"...'
	String emptyingTrash({required Object title}) => 'Emptying trash for "${title}"...';

	/// en: 'Trash emptied for "${title}"'
	String trashEmptied({required Object title}) => 'Trash emptied for "${title}"';

	/// en: 'Failed to empty trash: ${error}'
	String failedToEmptyTrash({required Object error}) => 'Failed to empty trash: ${error}';

	/// en: 'Analyzing "${title}"...'
	String analyzing({required Object title}) => 'Analyzing "${title}"...';

	/// en: 'Analysis started for "${title}"'
	String analysisStarted({required Object title}) => 'Analysis started for "${title}"';

	/// en: 'Failed to analyze library: ${error}'
	String failedToAnalyze({required Object error}) => 'Failed to analyze library: ${error}';

	/// en: 'No libraries found'
	String get noLibrariesFound => 'No libraries found';

	/// en: 'All libraries are hidden'
	String get allLibrariesHidden => 'All libraries are hidden';

	/// en: 'Hidden libraries (${count})'
	String hiddenLibrariesCount({required Object count}) => 'Hidden libraries (${count})';

	/// en: 'This library is empty'
	String get thisLibraryIsEmpty => 'This library is empty';

	/// en: 'No items match the active filters'
	String get noItemsMatchFilters => 'No items match the active filters';

	/// en: 'Reset filters'
	String get resetFilters => 'Reset filters';

	/// en: 'All'
	String get all => 'All';

	/// en: 'Clear All'
	String get clearAll => 'Clear All';

	/// en: 'Are you sure you want to scan "${title}"?'
	String scanLibraryConfirm({required Object title}) => 'Are you sure you want to scan "${title}"?';

	/// en: 'Are you sure you want to analyze "${title}"?'
	String analyzeLibraryConfirm({required Object title}) => 'Are you sure you want to analyze "${title}"?';

	/// en: 'Are you sure you want to refresh metadata for "${title}"?'
	String refreshMetadataConfirm({required Object title}) => 'Are you sure you want to refresh metadata for "${title}"?';

	/// en: 'Are you sure you want to empty trash for "${title}"?'
	String emptyTrashConfirm({required Object title}) => 'Are you sure you want to empty trash for "${title}"?';

	/// en: 'Manage Libraries'
	String get manageLibraries => 'Manage Libraries';

	/// en: 'Sort'
	String get sort => 'Sort';

	/// en: 'Sort By'
	String get sortBy => 'Sort By';

	/// en: 'Filters'
	String get filters => 'Filters';

	/// en: 'Are you sure you want to perform this action?'
	String get confirmActionMessage => 'Are you sure you want to perform this action?';

	/// en: 'Show library'
	String get showLibrary => 'Show library';

	/// en: 'Hide library'
	String get hideLibrary => 'Hide library';

	/// en: 'Library options'
	String get libraryOptions => 'Library options';

	/// en: 'library content'
	String get content => 'library content';

	/// en: 'Select library'
	String get selectLibrary => 'Select library';

	/// en: 'Filters (${count})'
	String filtersWithCount({required Object count}) => 'Filters (${count})';

	/// en: 'No recommendations available'
	String get noRecommendations => 'No recommendations available';

	/// en: 'No collections in this library'
	String get noCollections => 'No collections in this library';

	/// en: 'No folders found'
	String get noFoldersFound => 'No folders found';

	/// en: 'folders'
	String get folders => 'folders';

	late final Translations$libraries$tabs$en tabs = Translations$libraries$tabs$en.internal(_root);
	late final Translations$libraries$groupings$en groupings = Translations$libraries$groupings$en.internal(_root);
	late final Translations$libraries$filterCategories$en filterCategories = Translations$libraries$filterCategories$en.internal(_root);
	late final Translations$libraries$sortLabels$en sortLabels = Translations$libraries$sortLabels$en.internal(_root);
	late final Translations$libraries$advancedFilters$en advancedFilters = Translations$libraries$advancedFilters$en.internal(_root);

	/// en: 'No categories in this library'
	String get noCategories => 'No categories in this library';

	/// en: '(one) {${n} item} (other) {${n} items}'
	String categoryItemCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} item',
		other: '${n} items',
	);

	/// en: 'No favourites yet — long-press a movie or show to add it here.'
	String get noFavorites => 'No favourites yet — long-press a movie or show to add it here.';

	/// en: 'Shuffle library'
	String get shuffleLibrary => 'Shuffle library';

	/// en: 'No genres in this library'
	String get noGenres => 'No genres in this library';
}

// Path: about
class Translations$about$en {
	Translations$about$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	List<String> get changelog2295 => [
		'Debug logging now always saves to a file on the device — there is no logging switch any more',
		'After three starts in a row that never finish loading, the app saves a debug file by itself, in the app\'s folder on the device\'s storage, so a crashing TV leaves evidence behind',
		'Settings → Logs shows the last automatically saved debug file, its location, and a Share button — and the debug export is now a labelled row, not a bare download icon',
		'The debug file now opens with a short summary (app version, device, memory, last crash, failed starts) and then the full log — nothing is trimmed',
	];
	List<String> get changelog2300 => [
		'The guide no longer says \'No information available\' for a channel the big guide hasn\'t been checked for yet — on a cold guide open the big guide now starts on the first channel the quick guide can\'t answer, instead of waiting up to a minute',
		'A guide row no longer goes blank while its listings reload — while the reload is in flight the row shows the loading spinner instead of empty background',
		'Name matching now ignores the words \'channel\' and \'tv\', so \'FOX NEWS\' meets a guide entry called \'FOX NEWS CHANNEL\'',
		'The channels, programmes, and Reload counts all stay the same as before — this build fixes what the guide shows, not how much of the guide the feed covers',
	];
	List<String> get changelog2298 => [
		'The TV guide now keeps only the channels you are looking at, instead of holding the whole guide in memory — the rest is read from the saved guide file when you scroll to it',
		'The guide waits for the quick channel info to answer before it starts the big guide download, so opening the guide no longer starts a huge download right away',
		'On a low-memory TV the guide waits until you scroll before it loads the big guide at all',
		'The channels, programmes, and Reload counts all stay the same as before',
	];
	List<String> get changelog2301 => [
		'If the quick channel info is slow to answer, the guide no longer gives up on it and leaves the row empty for a day — it keeps waiting in the background and fills the row in when the answer arrives',
		'The guide now also understands channel info that arrives in a slightly different shape from the provider, so those rows show programmes instead of staying empty',
		'Reloading the TV details now records how the big guide was downloaded — its size, what changed, and which name it was asked under — so the report can say what the provider actually sent',
		'If you open the guide while something is playing and the rows stay empty, they now fill in by themselves when playback stops, instead of waiting until you reopen the guide',
		'The Reload report now also says how many of the first 200 guide rows actually show programmes, next to the big-guide count',
	];
	List<String> get changelog2299 => [
		'If the app fails to start three times in a row, it now opens an emergency debug log saver instead of crashing again — save the log and send it to us, or continue starting up as usual',
		'The saver asks where to save the file — the system save picker, or the app folder — and no special permission is needed for either one',
		'After saving you can share the file, restart the app, or close the app; skipping the saver resets the counter and starts up normally',
		'The debug log itself is unchanged — a short summary first, then the full log, settings, memory and last crash',
	];
	List<String> get changelog2304 => [
		'Live TV now loads the TV guide in the background, so scrolling the guide no longer stutters while the guide is still loading',
		'Refreshing the catalog no longer holds the whole channel and movie list in memory twice, so the app uses less memory at its peak',
		'Big jobs, refreshing the catalog, loading the guide and loading the home screen, now run one at a time instead of all at once, so the app uses less memory when it is busy',
		'The guide opens faster and uses less memory: it no longer rebuilds the whole channel list every time it fetches one channel\'s programmes',
		'Scrolling the guide is smoother: the guide no longer re-adds up all its row heights on every scroll frame, and rows repaint only when they change',
		'Pictures in lists now wait until you stop scrolling before loading, so scrolling stays smooth and uses less memory',
		'Posters and backdrops on a TV now decode at a smaller size, so scrolling through movies is smoother and uses less memory',
		'Live channels can now switch faster with the new \'Live low-latency zapping\' setting in Playback settings (may stutter on slow Wi-Fi)',
		'Live channels at 25 frames a second now play smoother on 120 Hz phone screens',
		'Live channels switch faster: the app now remembers when a channel\'s picture format was rejected, instead of trying and failing again on every switch',
		'The app now frees memory more eagerly after big jobs, so the next big job starts from a lower memory level',
		'Starting a video now frees memory first, so playback starts from a lower memory level',
		'Downloads now load their details a few at a time instead of all at once, so the app uses less memory at startup',
		'The optional ExoPlayer player now gives memory back when the phone is under pressure, like the main player already does',
	];
	List<String> get changelog2305 => [
		'The app is now built as a release build instead of a debug build, so it is smaller and starts faster',
		'When storage is nearly full the app now limits the guide and artwork instead of filling the disk, and refuses a catalog refresh that cannot fit',
		'After three crashes the rescue screen now offers opening the app without IPTV, so a bad guide cannot trap you at startup',
		'Refreshing the catalog and guide no longer holds whole downloads in memory, fixing the crash that could close the app during a refresh',
		'On a slow or flaky connection the TV guide download now picks up where it stopped instead of starting over, and shows its progress while it downloads',
		'A catalog sync that is interrupted now picks up where it stopped instead of starting over, and on mobile data it waits for Wi-Fi unless you allow it',
		'Updating the app now resumes a stalled download instead of starting over, and warns you before downloading if your storage is nearly full',
		'Series details now load on a slow connection instead of giving up after 30 seconds',
		'Updates now download just the version made for your device instead of one file for every device, so the download is smaller',
		'The app now knows what kind of device it is on — a small stick, a low-memory TV, or a powerful phone — and sizes its memory, guide, and pictures to fit',
		'On very low-memory devices the app now loads only live TV, search, favourites and playback at startup, and offers to load the rest when you tap Load more',
		'On low-memory devices the app now holds back extra work until after the first screen, so it opens sooner and is less likely to be closed by the system while starting',
		'Starting up now shows how long each server has been connecting, instead of a silent spinner, and a slow server no longer holds the app on the loading screen for twice as long',
		'Searching and scrolling no longer freeze while a catalog sync is running',
		'Searching on a slow device no longer lags behind your typing',
		'Posters now show a small preview first instead of staying blank until the full picture loads',
		'A new one-tap \'Low-end mode\' in IPTV settings applies the low-end defaults at once, and restores your old settings when you tap it again',
		'If the TV service cannot be reached on your Wi-Fi, IPTV settings now says so and offers a Retry button instead of silently trying again on every launch',
		'Switching catalog mode now asks first, because it re-downloads the whole catalog (about 1.5 GB)',
		'The guide now says when it is out of date, with a button to reload it, and if a catalog sync fails, IPTV settings now says why in plain words',
		'On very low-memory devices the catalog only syncs when you tap Sync now, and IPTV settings says so plainly',
		'A channel that has to use software decoding now warns you it may stutter, instead of stuttering with no explanation',
		'If a catch-up programme was not recorded, the player now says so and offers to watch live instead of silently jumping to live TV, and if the line is busy because someone at home is watching, it says the line is busy instead of saying the recording is missing',
		'New trial setting on TV: run menus and the guide at 1080p and switch to 4K only while video plays',
		'New trial setting on TV: draw the interface straight to a surface instead of a texture',
		'On narrow phones the bottom bar now shows icons only so all six tabs fit',
		'Text size on TV is now capped so large-text settings no longer break the guide layout',
		'The debug export now says which memory tier your device is on and why, and records memory at each startup step',
		'A new \'Benchmark mode\' switch in Settings, Logs records a fixed test run for measuring performance',
	];
	List<String> get changelog2327 => [
		'Fixed: downloaded TV episodes now sit under the right season in Downloads — episodes from different seasons used to pile into a single season',
		'Fixed: opening Downloads with a lot of saved episodes is faster — the app now reads their details in one go instead of one at a time',
		'Fixed: the TV guide\'s \'last updated\' time now only moves when new programmes actually arrive — an empty guide check no longer stamps a fresh time',
		'Fixed: importing a very large channel list now reads it line by line instead of holding the whole file in memory, and a damaged line no longer blocks the import',
		'Fixed: opening a TV service\'s movie or series hub now loads page by page instead of building the whole catalogue at once',
		'Fixed: lists now load in pages sized to your device, so low-memory TVs and phones stay smoother while browsing',
		'Fixed: flipping through the episodes of a season is faster — the list is built once and reused instead of rebuilt on every page',
		'Fixed: on low-memory devices the subtitle picture cache is now capped, so styled subtitles use less memory while playing',
		'New: the preview pictures you see while dragging the seek bar now only download when you actually drag — opening a video no longer downloads them for viewers who never scrub',
		'Fixed: on low-memory devices the player now caps how far ahead it caches a stream by time as well as size',
		'Cleanup: removed leftover unused code from the 2.26.0 update',
	];
	List<String> get changelog2328 => [
		'New: PlenTV is the new name — same app, new name and icon',
		'New: this is a fresh install as a new app — back up from the old app, install PlenTV, restore the backup. Your old backups still restore, and old links still open',
		'New: Quest headsets are now detected, so the controller thumbstick scrolls the right way',
		'New: bug reports and debug logs now go to our own GitHub issues',
		'New: downloads now save to your Downloads folder, so you can find them in the Files app',
		'Removed: the app no longer points at the old services or funding page',
		'Cleanup: the unused crash-reporting code is gone',
	];
	List<String> get changelog2329 => [
		'Fixed: TV show pages now show the details your TV service already sends — poster art, genres, cast, director, year and episode length — instead of a bare title and a star score',
		'Fixed: episode rows now show their own still image, and fall back to the show\'s poster when a still is missing, instead of a black placeholder',
		'Fixed: movie pages now show an Overview with plot, cast, director, genres, year and runtime',
		'New: movie pages now show Rotten Tomatoes, IMDb, TMDB, Metacritic and Letterboxd scores, like Plex does',
		'Fixed: the Discover banner and Continue Watching cards now show the show\'s art instead of a black panel',
	];
	List<String> get changelog2343 => [
		'New: the Super Spoof page now also holds the six Advanced settings (MPEG-TS, Prefer IPv4, VPN, tunnel and MASQUE transport, Reset) so they are all in one place; Backup and Restore now cover every setting including IPTV; Favourites is the first tab in IPTV libraries and shows on the home page; closing a video now stops its stream straight away, a show left playing in the background stops after a short while unless it is in the pop-out player, and a stalled live channel now fails instead of spinning forever; and long-pressing a title in Explore now has a Search this title option that opens Search and runs it for you',
	];
	List<String> get changelog2370 => [
		'Fixed: if the backup picker can\'t open PlenTV\'s own "Allow access to all files" page in settings, it now tries the app\'s own settings page, then the list of apps, then Settings itself instead of giving up — so on phones, Samsung and Quest it lands somewhere useful instead of nowhere. On the older Fire TV Stick, where that page doesn\'t exist at all, the picker now asks for storage permission right in the app instead of sending you to settings, and if you say no it tells you the way through the Stick\'s own menus: Settings, then Applications, then Manage Installed Applications, then PlenTV, then Permissions. The app still can\'t flip the switch for you — you turn it on yourself, on that page. Nothing else changes.',
	];
	List<String> get changelog2369 => [
		'New: on the Logs screen, press and hold Submit log to GitHub to add a short description first — what you were doing, or what to look for — and it is sent at the top of the GitHub issue with the log. A normal tap still sends the log straight away with no extra prompt. Fixed: importing a large TiviMate backup no longer runs out of memory on the TV — the backup is now decoded and unzipped from its file a piece at a time instead of being held in memory several times over. Also fixed: the backup picker now takes you straight to PlenTV\'s own "Allow access to all files" switch in settings instead of a list of apps, tells you when that page can\'t be opened, and shows the list again as soon as you come back; and the picker screen itself is now sized for the TV instead of phone-sized. Nothing else changes.',
	];
	List<String> get changelog2368 => [
		'Fixed: tapping Clear logs on the Logs screen no longer wipes the logs straight away — it now asks first, so a stray tap can\'t lose the debug log you were about to send. New: on Android TV, choosing a TiviMate backup file no longer fails when the TV has no file picker — the app now shows its own list of backup files from Downloads and attached storage instead, and picking one imports exactly as before. Also new: the TV guide now loads your favourite channels\' listings first, so favourite rows fill in before the rest; pressing BACK while the guide is showing another time jumps back to now first instead of leaving the guide; and the guide\'s preview now shows a picture on streams whose picture format the TV rejects, instead of staying black with sound. The guide is also bigger and easier to read on the TV: taller rows, bigger header, programme and channel text, a wider channel column and a narrower groups column, and the Compact, Standard and Large sizes now reach the header, channel names and columns too. Also new in the guide: it slides in from the right when you open it and out to the left when you go fullscreen; rows show \'No information\' straight away instead of sitting blank while their listings load; the long-OK menu and programme menu now offer Watch from start for programmes that have already started on a catch-up channel; there is a new Channel programmes view that lists a channel\'s programmes day by day with a date column on the right; and the programme playing now no longer shows in bold. Nothing else changes.',
	];
	List<String> get changelog2367 => [
		'Fixed: importing your TiviMate favourites no longer fails straight away with "Couldn\'t open that file." — the backup is now read on a background thread in a way that doesn\'t trip over the import screen itself, which was what made every import fail before the file was even looked at. A good backup now opens to its list of sources as it should. Nothing else changes.',
	];
	List<String> get changelog2366 => [
		'Fixed: importing your TiviMate favourites no longer fails with just "Couldn\'t open that file." when the backup can\'t be read — the app now says what went wrong instead. If it can\'t reach the file where it sits, it tells you to move it to the Downloads folder and pick it again; a backup whose channel list is stored in an older form, or whose file inside can\'t be opened, now gets its own plain message too. The file is also read straight from the picker now, so it works even when the picker can\'t hand over a file path. And if anything still goes wrong, the debug log records what happened instead of staying silent. Nothing else changes.',
	];
	List<String> get changelog2365 => [
		'New: you can now import your TiviMate favourites from a TiviMate backup file (.tmb) — pick the file, pick which of your TiviMate lists to take favourites from, and the app matches each favourite to the same channel on your connected service and adds it to your PlenTV favourites, telling you about any it could not match instead of guessing. Your TiviMate login inside the file is never saved or sent anywhere, and the unlocked backup is deleted straight after the import. Also new: the Live TV settings now have their own cable-box-guide section holding the beta switch, a Compact, Standard or Large guide size that applies straight away while the preview keeps playing, and the Default tab choice, which moved there from the main Live TV options. Also fixed: the TV guide now fills in its programme listings while the preview is playing instead of waiting for it to stop — it warms up from your saved listings when it opens and fetches the rows you scroll to first — and pressing BACK now leaves the guide search box and Assign EPG instead of getting stuck there. The mini player also waits for the decoder to be ready before it starts a channel, retries on a fresh player if the picture format is rejected, and its Retry and Watch in full screen buttons can now be reached with the remote. Nothing else changes, and the beta is still off unless you turn it on.',
	];
	List<String> get changelog2364 => [
		'New: if the app dies while starting on a Fire TV Stick, the next debug log can now say which step it died on — the app marks each step after it loads your saved details, gives each step a time limit instead of hanging, and writes down crashes in its own Android code that used to leave no record at all. This update does not fix the Fire Stick launch crash itself; it makes the next crash explain itself. The Fire TV app tile also shows a bigger, brighter TV mark that fills the tile. Also new: bare network rows in the guide (ABC, FOX, NBC, CBS and the rest) now fill themselves in from the national feed automatically — the app picks the feed entry with a full evening of programmes instead of one town\'s local station, and keeps the pick until you change it. And the app now quietly watches itself for lag and freezes: it notes what it was doing when the guide, search, programme listings, preview or Assign EPG got stuck, keeps the previous run\'s notes when it restarts, and the debug log now says plainly when no crash trace was saved instead of leaving that part blank. Also fixed: opening Assign EPG on a channel no longer freezes the app — the list of matching guide entries is now worked out once and off the screen\'s own thread instead of being re-scored over and over inside the sort, and typing in the picker no longer re-checks every entry per keystroke. Searching in the beta guide stays responsive when you hold Down — the results are worked out once per search instead of re-scanning the whole channel list on every press — and pressing arrows while a pop-up is open no longer moves the guide underneath it. When the guide opens and a lot of programme listings arrive at once, they now land together in one update instead of one by one, so the guide settles instead of stuttering. Nothing about how the app feels or looks changes, and the beta is still off unless you turn it on.',
	];
	List<String> get changelog2363 => [
		'Fixed: the live TV guides stop re-loading the programme listings every time you come back to them — leaving Live TV and coming back, or going fullscreen and back, no longer makes the listings fill in row by row again. The guides also stop fetching listings for channels you can\'t see while you\'re on another tab, and a row that already shows programmes no longer flashes empty when its listings refresh. The search box in the beta guide is also fixed: it no longer lets the guide show through while you search, and moving down through the results scrolls the list so the highlighted channel stays in view. Nothing else changes, and the beta is still off unless you turn it on.',
	];
	List<String> get changelog2362 => [
		'Fixed: the Search channels button in the beta guide opens a search box that now takes the remote when it opens, so you can actually type and search — before, it sat on top doing nothing while the remote still moved the guide underneath. Leaving Live TV now closes any open pop-up instead of leaving it sitting over the guide when you come back. Nothing else changes, and the beta is still off unless you turn it on.',
	];
	List<String> get changelog2361 => [
		'New: the beta cable-box guide is more polished — the preview window shows the picture now instead of sitting black with sound only, and going fullscreen from the guide cuts straight to the picture without the black loading screen, coming back to a playing preview. The programme text is bigger, closer to a regular TV guide. The long-press menu no longer jumps to Settings by mistake, and going back or left from the channel groups takes you to the main side menu like it should — the groups list also scrolls to follow you now, and there is a Search channels button at the top of the groups panel. Nothing else changes, and the beta is still off unless you turn it on.',
	];
	List<String> get changelog2360 => [
		'New: Search moved to the top of the TV sidebar, above Home — it is the first thing on the rail now, so it is one press up from Home. Home is still the screen the app opens on, and everything else in the sidebar stays exactly where it was.',
	];
	List<String> get changelog2359 => [
		'New: the beta cable-box guide is now much closer to a regular TV guide — the channel groups slide in smoothly instead of popping, the programme details are bigger with a progress dash showing how much is left, rows are tighter with bigger channel logos, and the preview sits where it should. A channel that fails to play now says why (like a 403 from the panel) and lets you watch it fullscreen anyway instead of retrying forever, and a channel with no guide data shows \'No information\' blocks instead of blank space. The Menu key now opens guide options (Manage groups), holding Left moves back through programmes, the F key favourites a channel, and the long-press menu has Assign EPG at the top plus Open in external player and Settings. Nothing else changes, and the beta is still off unless you turn it on.',
	];
	List<String> get changelog2358 => [
		'New: when the TV freezes and the app is killed for not answering the remote, the next debug log now says what the app was doing when it froze — the log carries the frozen step\'s own record (which thread was stuck and which one was holding the lock it waited on), what the app was last doing, and the one-line note the app left for itself. The log is also laid out so its summary survives even when the log is long. Nothing about the freeze itself changes in this update — this only collects the evidence, so the next freeze can be fixed for real.',
	];
	List<String> get changelog2356 => [
		'New: the \'Cable box guide (beta)\' switch moved — it now lives in Settings → Live TV, alongside the live TV source switches and the Default tab choice, instead of under Settings → Advanced. Nothing else changes: the beta guide itself works exactly as before, and the switch is still off unless you turn it on.',
	];
	List<String> get changelog2355 => [
		'New: a beta cable-box style guide for Live TV, in Settings → Advanced — turn on \'Cable box guide (beta)\' and the Live TV tab looks like a regular TV guide, with the channel groups sliding in from the left, a small preview window in the corner, and the programme details next to it. The usual guide is still there when the beta is off, and nothing else changes.',
	];
	List<String> get changelog2354 => [
		'Fixed: removing a TV service no longer leaves the screen dead for seconds — clearing its search rows now runs in the background instead of on the screen\'s own thread, and while it works the screen shows what is being cleared, step by step. Removing a service also now writes how long each step took to the debug log, so the next slow removal names the slow step instead of going silent. Also fixed: the red \'refused access\' banner no longer stays up after the panel answers again — once a check proves the panel is answering, the banner clears right away.',
	];
	List<String> get changelog2353 => [
		'New: signing in to a TV service you already added now asks whether to update that connection instead of adding a second copy of it. Each TV service in IPTV settings now has its own Remove button underneath it, showing when it was added, so two services with the same name can be told apart and just one removed; removing a service from a profile now really removes it everywhere once no profile is using it any more. A TV service no longer shows up as a person in the Accounts menu, and the extra \'trex\' profile that came with it is gone — the service itself, its channels, guide, favourites and settings are all still there. If the app crashes several times, the emergency log screen now has a button to send the log straight to us. And tapping Show more on a home-page category no longer freezes the TV — the list now loads a page at a time instead of all at once',
	];
	List<String> get changelog2352 => [
		'Faster all round: opening a movie or series category now shows the first titles straight away instead of loading the whole category first; the first catalog sync is quicker — it no longer downloads everything twice if you tap refresh while it is still running, and the guide can use fresh live channels before the whole sync finishes; long-pressing a movie or series now opens its menu straight away, with the category filling in a moment later; and a stream that stalls now tells you it has stalled and tries reconnecting on its own instead of sitting on a frozen picture',
	];
	List<String> get changelog2351 => [
		'New: long-pressing a movie or series from IPTV now shows the category it belongs to — for example NF — instead of File Info, which never worked for a stream. Tapping it turns that whole category off, so its movies and series stop showing up; turn it back on in IPTV settings. Categories that never showed up in the whole-groups list can now be turned off this way too',
	];
	List<String> get changelog2350 => [
		'Fixed: turning a whole group of channels off no longer freezes the app — the TV guide list is now rebuilt in the background instead of on the screen\'s own thread, so the remote keeps answering while it works; the same fix covers Reload TV details. Turned-off categories now sit at the bottom of their list, in alphabetical order, with the ones still on at the top. The download dialog now shows a real progress bar with how much has arrived and how fast it is coming, and the Update now dialog now shows live progress while the guide downloads in the background, plus how many of your channels matched. The guide settings screen now also shows how many channels and programmes the loaded guide holds',
	];
	List<String> get changelog2349 => [
		'Fixed: on a Meta Quest headset the 2D panel window now stays the size you drag it to — the app no longer snaps it back to the size it had before when the panel comes back into focus. The panel still reopens at the size you left it. The 3D movie screen is unchanged: its size, distance, curvature and depth are still set from the 3D sheet',
	];
	List<String> get changelog2348 => [
		'Cleanup and Quest 3D fixes: error messages are now consistent wherever something fails to load, a pop-out player attempt that fails now shows you a message instead of failing silently, and a handful of small fixes behind the scenes. On a Meta Quest headset the 3D depth slider now really changes the depth, and 3D detection now also reads the video file\'s own stereo mode, so a 3D file with no tag in its filename is still recognised as 3D. Signing in and the first checks also now wait for the VPN tunnel to finish starting instead of going out direct while it is still coming up',
	];
	List<String> get changelog2347 => [
		'New: on a Meta Quest headset, 3D movies (side-by-side and over-under, half and full) now play in real 3D — one picture per eye — on a screen floating over the real room, with a brightness slider for the room and the full set of 3D settings. The app still opens as a 2D panel you can launch while a game is running, like YouTube. VR180 and VR360 videos play wrapped around you, and the VR player has hand tracking, a controls panel over the movie, screen presets, subtitle depth, playback speed, chapters and a sleep timer. On phones and TVs nothing changes — 3D files still play flat, showing both eyes, so you can tell it is a 3D file',
	];
	List<String> get changelog2346 => [
		'Fixed: signing in now waits for the VPN tunnel to finish starting instead of going out direct while it is still coming up; the background catalog sync no longer runs direct on a schedule while the VPN is on — it waits for the next foreground sync, which rides the tunnel; and the M3U playlist check, the M3U health check, the guide-source check and the live-channel check now all go through the tunnel too',
	];
	List<String> get changelog2345 => [
		'Fixed: signing in to an Xtream connection now goes through the VPN tunnel when it is on, so a TV that could not log in while the tunnel was up can sign in now; and the sign-in attempt is now written to the debug log, so a failed login shows up there instead of failing silently',
	];
	List<String> get changelog2344 => [
		'New: on phones the Live TV categories are now a menu beside Guide instead of a row of chips, Favourites has its own button to the left of Guide, and Settings → Live TV has a Default tab choice so Live TV can open on Favourites; the six network settings (MPEG-TS, Prefer IPv4, VPN, tunnel and MASQUE transport, Reset) now live only on the Super Spoof page instead of in Advanced too; and long-pressing a title in Explore and tapping Search this title now opens Search and runs it — it did nothing before',
	];
	List<String> get changelog2342 => [
		'New: all the Super Spoof settings moved to their own page — Settings → Advanced → Super Spoof opens it, with the master switch on top and the name, network stack and extra headers underneath it. Nothing about what they do changed',
	];
	List<String> get changelog2341 => [
		'New: the player now opens IPTV streams through the in-app tunnel instead of straight from the panel — that\'s why shows still showed 403 even when the tunnel was connected. Note: this covers http:// streams only; the bundled player can\'t use the proxy for https:// streams, so those still go direct',
	];
	List<String> get changelog2340 => [
		'New: the tunnel now connects over MASQUE (WARP over port 443) instead of WireGuard (UDP 2408) — your home Wi-Fi blocks UDP 2408, which is why the tunnel started but never carried any traffic. MASQUE uses the same port as normal web traffic, so it gets through. You can switch back to WireGuard on the Super Spoof page (Settings → Advanced → Super Spoof), under Tunnel transport, and pick how MASQUE connects (Auto, H3 or H2) right below it',
	];
	List<String> get changelog2339 => [
		'Fixed: the tunnel wouldn\'t start at all — its log file pointed at a folder that didn\'t exist, because the app and the tunnel named two different folders. The app now makes the folder before starting, and if it ever can\'t, it starts without the log file instead of failing. Also fixed the tunnel\'s address, which had the port number stuck on it so it could never resolve, and the address check, which made the same mistake and wrongly said it doesn\'t resolve',
	];
	List<String> get changelog2338 => [
		'Fixed: the VPN tunnel started but couldn\'t reach anything — it couldn\'t look up Cloudflare\'s address, because the app gave it no DNS of its own and the phone\'s DNS feed was switched off. The tunnel now uses its own DNS (1.1.1.1) to find Cloudflare, logs what it finds, and the startup check waits a few seconds instead of deciding instantly. Also added a Reset WARP registration button in Settings under Advanced, in case the sign-up itself ever needs a fresh start',
	];
	List<String> get changelog2337 => [
		'Fixed: turning on VPN (WARP) showed the tunnel as on but nothing loaded — the setup sent a blank account ID, so Cloudflare ignored the connection. The app now sends the ID from your sign-up, waits for the tunnel before the first provider check, and tests that the tunnel really carries traffic after it starts',
	];
	List<String> get changelog2336 => [
		'Fixed: turning on VPN (WARP) still failed to start — the tunnel setup told the engine to watch the network with a placeholder that always fails; it now runs without the watcher, and the tunnel starts',
	];
	List<String> get changelog2335 => [
		'Fixed: turning on VPN (WARP) failed to start — the tunnel setup sent the addresses without their network sizes, so the tunnel engine refused them; they now go out with their sizes, and the tunnel starts',
	];
	List<String> get changelog2334 => [
		'New: Settings → Advanced has a “VPN (WARP)” switch — the app can route its own provider requests through Cloudflare\'s free WARP network, so they come from a different address. Off by default; nothing changes unless you turn it on',
		'New: turning the VPN on first shows Cloudflare\'s terms — the app only signs up for a free WARP account after you accept them, and the switch stays off until the sign-up works',
		'Fixed: while the VPN is on, provider requests (catalog, streams, and artwork from the provider) go through it — and if the tunnel drops, they stop instead of going out directly',
	];
	List<String> get changelog2333 => [
		'New: all the spoofing now lives in one place — Settings → Advanced → Super Spoof. The name, the network stack and the extra headers are separate switches under it, so you can change one without touching the others',
		'Fixed: the Super Spoof name list now has Custom too, like the main User-Agent list — the custom name you type is the same one in both places, so nothing gets lost',
		'New: Super Spoof has a “Platform (Android)” transport choice — the provider requests go out over Android\'s own built-in connection, the same one other TV players use, instead of the app\'s own or Chrome\'s. It only runs while Super Spoof is on, and it falls back to today\'s requests if it can\'t start',
		'Fixed: the spoof headers now also send the same keep-alive line other players send, so the requests match them header for header',
	];
	List<String> get changelog2332 => [
		'Fixed: with Super Spoof on (Settings → Advanced), the app\'s provider requests now ride Chrome\'s network stack instead of Dart\'s own — the same fingerprint a normal Android player sends',
		'Fixed: the app now says in the log which network stack its provider requests use, so you can see whether Chrome\'s stack or Dart\'s is in use',
		'Fixed: if Chrome\'s stack can\'t start on a device, the app falls back to today\'s requests instead of failing',
		'Added: Settings → Advanced has a “Prefer IPv4” switch — provider requests connect over IPv4 only, like the Fire Stick, for Wi-Fi networks that refuse the phone\'s IPv6 connection. Off by default',
		'Fixed: Retry works again after a refusal — tapping Retry on a refused show, or Test on the Connection refusals screen, sends one real test with your current settings instead of waiting out the hold',
	];
	List<String> get changelog2331 => [
		'Fixed: the app now talks to your provider the way an ordinary Android player does — a real player name instead of a bare “VLC” — so Wi-Fi networks that tell the app apart from a player stop refusing it',
		'New: Settings → Advanced has a “Request live TV as MPEG-TS” switch — live channels come as .ts streams like other TV apps instead of HLS playlists. Off by default; try it if live TV still gets refused on your Wi-Fi',
		'Fixed: the player now checks its user-agent actually landed, and says so in the log when it didn\'t',
		'Fixed: opening Movies or TV shows with no saved catalogue no longer fires a burst of requests at once — the load is paced, and it stops if the provider refuses',
		'Fixed: a background catalogue sync that gets refused is never retried',
	];
	List<String> get changelog2330 => [
		'New: the catalog refresh keeps going when you lock the phone or switch to another app, and no longer says “failed” just because the screen went off — come back to a loaded catalog',
		'Fixed: the catalog refresh now shows how much has downloaded while it runs, and each section (live, then movies, then series) appears as soon as it lands',
		'Fixed: a movie page opens right away and fills in its details as they arrive, instead of making you wait for them first',
		'Fixed: Continue Watching and Favourites now load promptly instead of waiting on each row in turn',
		'Fixed: episode cards now fall back to the show’s poster when the episode still can’t be shown, including shows you were already watching',
		'Fixed: star scores of 0 no longer show as “★ 0” — a missing score simply shows nothing',
		'Fixed: movie details (score, country, runtime) now come from the full movie information, and the runtime shown is the one the player actually measured',
		'Fixed: TV show pages now use the full set of backdrop art your service sends',
		'Fixed: finished downloads no longer leave invisible files behind in Downloads, and a download that ends up empty no longer stays hidden',
		'Fixed: starting a video now frees the browsing catalogues from memory first, so playback has more room — the TV guide stays loaded',
		'Fixed: “Last updated” for the TV guide only changes when a real guide actually arrives, not when an empty refresh runs',
		'New: Super Spoof in Settings → Advanced — makes the app look like a generic player to your provider, for Wi-Fi networks that block the app\'s own requests. Off by default; turn it on if a load keeps getting refused',
	];
	List<String> get changelog2326 => [
		'Removed: Trakt, Simkl, MyAnimeList and AniList are gone — the app no longer signs in to them or sends them your watch progress. MDBList stays, so Rotten Tomatoes, IMDb, TMDB, Metacritic and Letterboxd scores still show',
		'Removed: the anime title mappings are gone — the app no longer downloads anything from the creator\'s servers, and AniList and MyAnimeList entries no longer get extra IDs from that file',
		'Fixed: Downloads now loads its details in one place instead of two, so fixes to the list can\'t drift apart again',
		'Fixed: opening Downloads no longer starts the same details refresh twice at once',
		'New: About → What\'s new now lists every release up to this one instead of stopping at 1.4.5',
		'Fixed: looking up a series in a big list is now instant instead of scanning every show each time',
		'Cleanup: removed leftover code, unused settings text and outdated comments from the 2.26.0 update',
	];
	List<String> get changelog2325 => [
		'Fixed: downloaded TV episodes and movies from IPTV now stay listed in Downloads after you restart the app — they used to vanish from the list even though the file was still on your phone',
		'Fixed: opening Downloads now fills in any missing episode details once your TV service is connected',
		'New: the app now saves each download\'s show, season and episode details together with the download, so the list works even when your TV service can\'t be reached',
		'Fixed: if a download\'s details were never saved, the app now rebuilds them from the file on your phone instead of showing an empty list',
		'Fixed: a rebuilt listing is replaced with the proper details from your TV service as soon as they\'re available',
		'Fixed: deleting a download now also clears its saved details, so nothing stale is left behind',
	];
	List<String> get changelog2324 => [
		'Fixed: a download that times out partway now picks up where it left off instead of starting again from 0% — the half-downloaded file is no longer deleted when the run times out',
		'Fixed: when a download run times out it now pauses and carries on from the same spot instead of failing and starting over',
		'New: Settings → IPTV now has a download run timeout — 2, 3, 4, 6 or 9 minutes, 2 by default',
		'Fixed: the pause message no longer blames the server when a download restarts from the beginning — it says what actually happened',
		'Fixed: the debug log now records why a download is waiting to retry, instead of always saying "no exception"',
		'Fixed: a download\'s place is now remembered even if the app is closed before it retries',
	];
	List<String> get changelog2323 => [
		'Updated: the app is now built on the latest Plezy release, with a newer video engine under the hood',
		'New: libraries now have a Genres tab for movies and shows, so you can browse by genre',
		'New: if you leave a video paused and come back later, the app now asks which profile to continue with instead of resuming silently',
		'New: shuffle now works on Plex and Jellyfin libraries',
		'New: when a server refuses a video, the app now offers to play a converted version instead of just failing',
		'Fixed: pictures and posters now load with fewer repeated downloads, so browsing a big library is smoother',
	];
	List<String> get changelog2322 => [
		'Fixed: downloaded episodes now group under their show name and season in Downloads, instead of each episode showing up as its own show',
		'Fixed: episodes you already downloaded now show under the right show and season without having to download them again',
		'Fixed: a download the system stops partway now picks up where it left off instead of starting again from 0%',
		'Fixed: a download that restarts from 0% once now pauses and tells you why, instead of looping back to 0% again and again',
		'New: downloads are now less likely to be stopped by the system in the middle of a transfer',
		'New: the debug log now records when the system stops a download and whether it resumes or starts over',
	];
	List<String> get changelog2321 => [
		'New: the profile picture now sits in the bottom bar, on the far right — tap it for your profiles, Downloads and settings',
		'New: Downloads moved out of the bottom bar and into the profile menu',
		'New: Search moved to the far left of the bottom bar, before Home — Home is still the screen you land on when the app opens',
		'Fixed: restarting the app no longer re-downloads the whole TV guide every time — the app now recognises the channel list it already has instead of thinking it changed on every launch',
		'New: opening the app no longer starts a guide download when the saved guide is still fresh — it refreshes once a day around 04:00, when the channel list really changes, or when you tap Reload',
		'Fixed: a memory warning on a powerful phone no longer throws the guide out of memory right after it loaded — it only drops the guide when the phone is genuinely short on memory',
	];
	List<String> get changelog2320 => [
		'Fixed: a download that gets cut off now picks up where it left off instead of starting over from 0% — the app keeps the part it already downloaded and resumes it',
		'Fixed: if a download can\'t resume because the panel won\'t allow it, it now pauses with the reason shown instead of silently starting over again and again',
		'Fixed: reassigning a channel\'s guide now refreshes that row straight away — you no longer have to close and reopen the guide to see the new programmes',
		'Fixed: Reload now keeps showing the guide you already have while the new one downloads in the background, instead of emptying the guide for a minute',
		'New: a setting under Settings, IPTV lets you choose whether downloads keep running while you watch something, or pause until you stop watching — downloads keep running by default',
		'Fixed: the Downloads screen now shows the real progress of a show\'s episode while it downloads, instead of saying nothing is queued',
	];
	List<String> get changelog2319 => [
		'Fixed: once the panel refuses access, the app now stops asking it again for five minutes instead of retrying for minutes on end — retrying during a block can stretch it out',
		'Fixed: the guide now spaces out its channel requests so it stays under the panel\'s flood limit instead of firing them all at once',
		'New: when the guide can\'t reach the panel it now shows the last guide it downloaded, with the date it was last updated, instead of empty rows',
		'New: the access-denied banner now has a button that opens Connection refusals, so you can see exactly what the panel said',
		'Fixed: the Retry buttons on a refused connection no longer re-fire the same refused request — they say the connection is refused instead',
		'New: the debug log now records whether the phone reaches the panel over IPv4 or IPv6, so the next export can tell them apart',
		'Fixed: the video player now sends the same name as the rest of the app on every request, instead of sometimes sending its own',
	];
	List<String> get changelog2318 => [
		'Fixed: once the guide guesses which local station fills a bare channel row, the app now remembers that pick instead of guessing again every time you open the guide — the same rows show the same programmes on every load. Assign still overrides it by hand',
	];
	List<String> get changelog2317 => [
		'Faster: the guide no longer rebuilds its channel indexes every time you scroll — moving through the guide is now quick instead of taking seconds per screen',
		'Fixed: loading the channel, movie and series lists for the first time no longer holds each whole list in memory at once, so a fresh install is much less likely to run out of memory on a TV',
		'Fixed: the weekly catalog refresh now reads the lists one row at a time instead of all at once, cutting its biggest memory spike',
		'New: when a video starts playing on a low-memory TV, the app now drops the browsing lists and posters it does not need until you come back, freeing room for playback',
		'New: the debug log now records memory at each startup step on its own, so the next TV export shows exactly which step owns the startup peak',
	];
	List<String> get changelog2316 => [
		'Fixed: the four bare FOX, NBC, CBS and PBS rows now fill from a local affiliate\'s guide — the guess now recognises affiliate names shaped like a callsign and city, not just a channel number',
		'Fixed: the US guide preset now adds cleanly — a big guide file is no longer rejected part-way through its description — and a guide with one broken programme still loads the good ones around it',
		'Fixed: the Assign guide list now puts the closest matches on top — your channel\'s own affiliate first, then other US affiliates, with other countries at the bottom',
	];
	List<String> get changelog2315 => [
		'New: channels with no guide ID now fill from the closest US affiliate when the guide has one — FOX, NBC, CBS and PBS rows fill with an affiliate\'s guide. The Reload report counts these separately as \'affiliate guess\', so a guessed row is never shown as a certain match',
		'Fixed: the debug log and the channel details now name an affiliate guess as a guess, and you can keep a guessed guide for a channel from its details',
	];
	List<String> get changelog2314 => [
		'New: EPG sources can now be a .xml.gz file — the guide the US preset uses is compressed, and it used to be rejected',
		'New: a one-tap \'US guide (epgshare01)\' in EPG sources. It fills US cable and sports rows the provider guide misses. It does not carry the national FOX, NBC, CBS or PBS feeds, so those four rows stay empty — no guide we could verify carries them',
		'Fixed: the debug log now says when a guide row was served from the saved guide, so a log can tell that apart from a row that was never fetched',
	];
	List<String> get changelog2313 => [
		'Fixed: the \'Check M3U guide IDs\' button no longer gives up after 150 seconds — it shows live progress, keeps going while the playlist downloads, and picks up where it stopped after a stall',
		'Fixed: applying the guide IDs from the playlist no longer overwrites a guide ID you assigned by hand',
		'The Reload report now says plainly how many channels matched from the provider feed, and what the short guide showed — or that the guide was never opened',
		'Fixed: a guide row that was blank and then gains a guide ID now fills in without leaving and reopening the guide',
	];
	List<String> get changelog2312 => [
		'Fixed: the \'Check M3U guide IDs\' button no longer fails on the big playlist — it reads the playlist in pieces, skips turned-off categories, and can now apply the guide IDs it finds',
		'Fixed: a channel whose name matches more than one guide channel now picks the first one instead of staying blank',
		'Fixed: guide rows that loaded empty are now retried, so they can fill in instead of staying blank',
		'New: search in \'Channels without guide\' — type a channel name to jump straight to it, and the Assign list now puts the best-matching guide channels first',
	];
	List<String> get changelog2311 => [
		'Fixed: signing in to Plex no longer hides your IPTV channels — they stay visible under every profile',
		'Fixed: Log out now says it deletes everything in the app before you confirm — and you can sign out of just one Plex account instead',
		'Fixed: a Plex profile that asks for a PIN no longer blanks your libraries when the app checks it in the background',
		'Fixed: after restoring a backup, the app now picks up the restored profile straight away, and its channels load on their own',
	];
	List<String> get changelog2310 => [
		'Fixed: after a Reload, the guide could download its big guide file three times — it now downloads it once',
		'Fixed: rows left blank because you switched apps while they were loading now refill when you come back, without downloading again',
		'Fixed: switching away and back no longer drops the guide you just loaded, on phones and tablets with plenty of memory',
		'The guide now fills in a few more channels whose names carry a language tag instead of a country — the Reload total moves only a little',
		'The Reload count still won\'t jump: the guide file only covers about 5,700 channels, so most rows fill in as you scroll to them',
	];
	List<String> get changelog2309 => [
		'This build installs as a new app next to the old one — back up everything on the old app first, then restore it here',
		'Signing in to MyAnimeList and AniList now goes straight to each service, instead of through the app maker\'s server',
		'The TV app and the Linux app now show the app\'s name everywhere',
	];
	List<String> get changelog2308 => [
		'Fixed: the TV guide could lose its saved copy when the app cleared its guide data at the same moment it was saving it — the guide now saves reliably and doesn\'t need to download again',
		'Fixed: the guide stopped asking the TV service for the same channel\'s listings over and over when you scroll — one request per channel, with a short pause after an interrupted one',
		'Fixed: some videos showed a black or frozen picture on the first play because the phone\'s video hardware rejected the picture format — the app now remembers and starts those videos the way that works',
		'Fixed: the channel-list check could show a confusing technical message when the connection timed out — it now says plainly that the connection timed out',
		'The emergency debug log now records what the app was doing when it freezes, and which exit ended the last session, so the next log actually answers those questions',
		'The TV guide now fills in channels it used to leave blank — including UK Sky Sports channels, which were being blocked by mistake',
		'The guide now tries more than one place for each channel\'s programmes, so if one source fails the next one picks it up instead of leaving the row empty',
		'You can now see, for any channel, which source its guide data came from',
		'The app now checks whether the other kind of playlist (M3U) carries guide IDs the main login doesn\'t, and uses them if it does',
		'You can now back up everything — all settings, connections, favourites and guide data — to one file, and restore it on a fresh install',
		'Sending a debug log now goes to our GitHub repo as an issue, instead of the app maker\'s server. Your log is cleaned of names, addresses and passwords on your device before it is sent.',
		'The crash reporter, the poster upload and the donation link are gone, so they no longer send anything to the app maker\'s servers.',
	];
	List<String> get changelog2307 => [
		'The update screen now shows the version, the device type and the download size under the Download button, so you can see what you are about to download',
		'If an update has no build for your device, the app now says so plainly instead of offering a download that cannot install',
		'On a TV, saving the debug log now puts it in Downloads where you can find it, instead of a hidden app folder',
	];
	List<String> get changelog2306 => [
		'The guide now opens with programmes already on its rows: after a reload the app puts the rows you were looking at into the guide before you scroll',
		'Scrolling the guide no longer re-reads the whole guide file for every row — the guide is now stored as a quick lookup, so rows fill in fast',
		'When the quick guide has a programme with no name, the row now fills it in from the provider guide instead of leaving it blank',
		'The reload report now says how many of the rows on screen already have programmes, instead of counting the first rows in the list',
		'Rows that mix the quick guide with the provider guide now say Mixed, so you can tell where each programme came from',
	];
	List<String> get changelog2303 => [
		'Checking the M3U guide IDs no longer fails when the playlist is slow to download, and if it does fail it now says so in plain words instead of showing a technical error',
		'The Reload report now says how many sampled guide rows had simply never been opened yet, instead of making it look like there was no guide data at all',
		'The Reload report no longer runs off the bottom of the screen — it scrolls',
		'The downloaded guide is now saved to the device reliably, so the next start reads it from there instead of downloading it again',
		'Live TV scrolling is smoother: a guide row that loads now updates just that row instead of rebuilding the whole guide, and the guide no longer re-sorts all its channels on every update',
		'One mistyped field in the provider\'s lists can no longer wipe out a whole category of channels, movies or guide listings',
		'Starting playback, opening the channels-without-a-guide list, or checking a favourite now shows a plain message when the provider cannot be reached on a fresh install, instead of failing',
	];
	List<String> get changelog2302 => [
		'On a TV, the Export, Upload, Copy and Clear rows on the Logs screen can now be reached with the remote — press Down from the top of the screen to move through them, and the arrows still scroll the log text when you are reading it',
		'Movies and series now download straight to a file instead of being held in memory all at once, so the home screen no longer runs out of memory and crashes on a low-memory TV',
		'If the movie or series download is slow, the home screen now shows the last saved movies and series instead of an empty screen — and a finished download is saved on the device, so the next start reads it from there',
		'If the app crashes three times, for any reason and not just while starting, it now opens the emergency debug log saver so you can save the log — the saver now says the app crashed instead of saying it failed to start',
	];
	List<String> get changelog2297 => [
		'Browsing movies, series and the TV guide now reads pages from the saved catalog on your device, instead of holding the whole catalog in memory',
		'The guide, the movie and series lists, and the category counts all show the same channels and movies as before',
		'Reloading the TV details still shows the fresh channels right away, and the saved catalog catches up behind it',
		'If the saved catalog is not ready yet, everything still works the old way from the downloaded lists',
	];
	List<String> get changelog2296 => [
		'Refreshing the catalog now uses less memory: each list is downloaded straight to a file and read once, instead of being held in memory and read three times',
		'The refresh still keeps the same safety checks — a partial or empty list keeps your old channels and movies instead of wiping them',
		'Hidden categories still stay out of search and the saved catalog, and showing one again still needs a refresh',
		'The scheduled background refresh uses the same lighter path',
	];

	/// en: 'About'
	String get title => 'About';

	/// en: 'Open Source Licenses'
	String get openSourceLicenses => 'Open Source Licenses';

	/// en: 'Version ${version}'
	String versionLabel({required Object version}) => 'Version ${version}';

	/// en: 'A beautiful Plex, Jellyfin, and Emby client for Flutter'
	String get appDescription => 'A beautiful Plex, Jellyfin, and Emby client for Flutter';

	/// en: 'View licenses of third-party libraries'
	String get viewLicensesDescription => 'View licenses of third-party libraries';

	/// en: 'What's new'
	String get changelogTitle => 'What\'s new';

	List<String> get changelog2271 => [
		'A dead channel no longer holds the spinner for 30 seconds — live TV gives up after 10 seconds and tells you, while movies and shows keep the 30 second wait',
		'Changing channels is faster: the next and previous channels are tuned in the background while the current one plays, so a zap skips the wait — and a channel whose guide already said no fails straight away instead of opening a dead stream',
		'A stream the provider briefly refuses (too many requests, or a 403 that may just be a busy moment) is now retried once after a short wait before the app gives up — a refusal that sticks still shows the access message, not an offline screen',
	];
	List<String> get changelog2270 => [
		'Search now reads from a catalog downloaded to your phone instead of asking Trex every time — a search makes no provider requests at all once the catalog is synced, so it is faster and stops looking like a flood of requests',
		'The catalog syncs once a week by default (change it in Settings → IPTV → Catalog sync interval) or whenever you tap Sync catalog now — and the app no longer re-downloads the whole catalog every time it starts, it opens from the file on your phone',
		'Settings → IPTV shows how big the IPTV cache is, and the search screen shows when the catalog was last synced',
	];
	List<String> get changelog2269 => [
		'Live TV, movies and shows now introduce themselves to Trex with the same name as the rest of the app — VLC — instead of showing up nameless, so the provider stops refusing the video while letting the browsing through',
		'Posters and channel logos use that same name too, so Trex sees one app everywhere, not three',
		'If Trex still refuses a stream after this update, try a different name in Settings → IPTV → Xtream User-Agent — VLC, IPTVSmartersPro, a browser name, or your own',
	];
	List<String> get changelog2268 => [
		'Searching no longer disconnects Trex: a slow or busy provider used to flip the app into offline mode mid-search — a bad connection now just waits instead of disconnecting, and it takes three failures in a row before the app calls a server offline',
		'Search makes far fewer requests to the provider: at most 8 at a time instead of up to 96, and a search that times out — or one you leave — now stops its requests instead of leaving them running in the background',
		'If Trex does go offline it now reconnects on its own, and if Trex refuses access while no server is online you will see the refusal message instead of the offline screen',
	];
	List<String> get changelog2267 => [
		'Trex was refusing the app while TiviMate worked — the app sent no name with its requests, so the provider saw an unknown player. It now sends VLC, the name most providers accept',
		'Settings → IPTV → Xtream User-Agent lets you change that name — VLC, IPTVSmartersPro, a browser name, or your own — without waiting for an update',
		'If Trex still refuses access after this update, the provider only allows specific names for this account — that one needs the provider to allow it',
	];
	List<String> get changelog2265 => [
		'Scoped search is fixed: searching inside Trex — Series no longer shows Plex movies — the app was hiding other libraries by name, and a movie with no library attached slipped through both filters',
		'Series search: when a search comes up empty it now checks the missing categories faster, and a repair that finds missing shows saves them, so the next search does not have to look again',
		'A half-empty list from the provider can no longer overwrite the good saved list on the phone',
		'Game of Thrones in Trex series still depends on the provider fixing its series list — it is currently returning only a few hundred shows, and no app can find one it does not list',
	];
	List<String> get changelog2266 => [
		'Quest: the TV interface stays, and the controller can now drive it — the thumbstick moves through Discover and the rows, and the controller works as a mouse in the player',
		'Scrolling on Quest now follows the controller, and every menu has a button you can click instead of pulling down',
		'This update only changes how the app is driven on Quest — nothing else in the app changed',
	];
	List<String> get changelog2264 => [
		'Series search is fixed for real this time: the app was searching a saved list that was missing whole categories — including the one Game of Thrones sits in — and it trusted that list without a second look. When a search comes up empty it now checks the categories the saved list does not cover',
		'The first search after this update may take a few seconds — that is the repair running, not a freeze',
		'Version numbers change with this build: the app is now 1.0.0, built on Plezy 2.25.0. The next updates will be 1.0.1, 1.0.2 and so on, and the in-app updater understands the new numbers',
		'Settings → IPTV → Last search now shows how many matches your turned-off categories hid, and where each section\'s list came from (saved on the phone, fresh from the provider, or pieced together per category)',
	];
	List<String> get changelog2263 => [
		'Live TV, Movies and Series sections on the Trex categories screen now collapse, so you can jump to a section faster',
		'Category initials now turn off every category with those initials, and turning categories off no longer reloads everything',
		'Series search: “game of thrones” in Trex — Series now finds the show on a cold start, and if matches are hidden by turned-off categories the empty state says so',
		'Series detail now shows real Season rows with their episodes instead of treating episodes as seasons',
		'Catch-up: when the provider has no recording for a programme, the mini-player says so plainly and offers Watch live instead of a generic failure',
		'Mini-player: the black layers covering the video are gone and the video position is sent before playback starts (still unproven on a real phone — Settings → IPTV shows the video position and whether a frame arrived)',
		'Long-press a channel in the guide for a menu: Hide channel or Add to favourites; hidden channels can be un-hidden in Settings → IPTV',
		'The guide has a category picker (Live TV categories only, only the ones you left turned on) — it filters the loaded rows, no re-fetch',
		'Guide programmes now also match by channel name when the provider\'s channel ids don\'t line up, and Settings → IPTV shows how much of the guide has programmes',
	];
	List<String> get changelog2262 => [
		'Categories now scroll smoothly — the list only builds the rows on screen instead of all 1,200 at once',
		'Live TV mini-player should show video now: the app finally tells Android where the video goes, so the picture sits in the mini-player instead of hidden behind the guide',
		'Catch-up now plays from the start of a past programme — the app was asking the provider for the time in a format it does not accept',
		'When a channel will not start, Settings → IPTV now says why instead of just showing “Could not start the live channel”',
	];
	List<String> get changelog2261 => [
		'Live TV mini-player should show video now, not just sound — it reveals itself even when the player never reports its first frame',
		'Settings has a new Mini-player readout that says how the last tune showed its video, for figuring out any black video left',
		'Turning categories off no longer touches Plex — Plex libraries stay loaded while Trex filters change',
		'Searching the guide under one source (Trex or HOME PC) now searches that source, and jumping to a result switches source if needed',
		'Settings → Live TV has a switch per server, so Plex live TV can be turned off while Trex stays on',
		'Categories are now one screen per connection — every category listed with its count, every switch takes effect straight away',
		'The Live TV guide now loads from a saved copy of the programme guide, so it opens fast instead of loading forever',
		'Every IPTV library (Movies, TV/Series) has a Favourites tab — long-press a movie or show to add it',
	];
	List<String> get changelog2260 => [
		'Turning a country or region off or on now takes effect straight away — before, the lists could take up to two minutes to catch up',
		'Refreshing playlists or switching a library now updates the lists straight away too',
		'Settings now shows the last crash the app recorded, so a crash can be figured out from the phone',
		'If the app closed without shutting down cleanly, Settings says so — even when no crash was recorded',
		'The “Last search” readout in IPTV settings now shows straight away instead of waiting on the series check',
		'Fixed the Discover header overflowing on narrow phones',
	];
	List<String> get changelog2259 => [
		'Live TV channels can be searched now, just like movies and TV shows — searching finds channels too',
		'TV show search is fixed: it no longer gives up while the show list is still loading',
		'Movie and TV show lists now load from the phone first, so browsing feels quicker after the first open',
		'Movies and TV libraries always show up now, even if every category in them is turned off',
		'Turning off a country or region now actually hides those categories everywhere — in the lists, the guide and search',
		'The small Live TV player shows video again, not just sound',
		'Settings now shows what your last search found, and where it came from, so a search that finds nothing can be figured out',
	];
	List<String> get changelog2258 => [
		'Live TV now plays in a small player at the top of the guide on your phone, so you can watch while you browse what\'s on',
		'Tapping another channel in the guide switches the small player to that channel — scrolling the guide never restarts it',
		'The small player has play/pause, mute and a fullscreen button, and catch-up still works from the guide',
		'Turning the phone sideways plays video full screen like before — the small player is for holding the phone upright',
		'The library title no longer runs off the edge on narrow phones — long names like trex — Movies now shorten with …',
	];
	List<String> get changelog2257 => [
		'Your channels, movies and shows are now saved on the phone, so they load straight away instead of downloading every time you open the app',
		'When the saved copy gets old, the app shows it straight away and quietly fetches the new one in the background',
		'Refresh playlists in IPTV settings now clears the saved copy too, so you always get fresh data',
		'The saved copy is per connection, so two IPTV sources never mix each other up',
		'Pictures and posters still load from the internet as before — only the lists are saved',
	];
	List<String> get changelog2256 => [
		'Updates now download inside the app, with an Install button when the download finishes — no browser needed',
		'Name initials are now Category initials: turning one off hides every category with it, so you can switch off a whole region at once',
		'The initials list is in alphabetical order',
		'Search now uses the full series list as well as the per-category sweep, so TV shows are found even when the per-category calls come back empty',
		'New Series catalog readout in IPTV settings shows whether the catalog loads on your phone',
	];
	List<String> get changelog2255 => [
		'Search now finds TV shows, even the first time you search after opening the app',
		'You can search inside one library — pick it above the search results',
		'Catch-up is here: Watch from start sits next to Play, and a show that\'s already on offers Start from beginning',
		'The live scrubber now covers the show you\'re watching, or the hour block when there\'s no guide info',
		'Fixed the catch-up window so it reaches back days, not seconds',
	];
	List<String> get changelog2254 => [
		'Search finds TV shows again — a query matching lots of movies no longer hides the series',
		'Search results are grouped into Movies, TV Shows, Live TV and other libraries, with chips to jump between them',
		'The TV guide now shows Loading guide… while it loads, and a tap-to-retry message when it fails',
		'The guide loads the quick per-channel data first while the big guide file downloads in the background',
		'Name initials can be turned off in IPTV settings — repeating initials like EN, ES or NF, grouped with the categories',
	];
	List<String> get changelog2253 => [
		'IPTV favourites: one favourites screen for channels, movies and TV shows — favourites now stick',
		'Movies and TV libraries have a Categories tab with the provider\'s own categories',
		'Movies can be downloaded now',
		'The TV guide is saved on the phone, so it loads faster and survives a restart',
		'The guide now comes from your login, like TiviMate',
		'Search finds IPTV movies and shows again',
		'Movies browse loads again, and series titles no longer carry the category tag',
		'This version needs one fresh install (uninstall, then install) — after that, updates install over the top',
	];
	List<String> get changelog2252 => [
		'TV guide (EPG) now loads for IPTV channels',
		'EPG settings: how many days to load, how often it updates, past days to keep',
		'TV/Series library now loads — one bad row no longer kills the whole catalog',
		'Categories split into Live TV, Movies and TV/Series — each opens and closes on its own',
		'Channels with no guide data show tappable one-hour blocks saying No information available, with catch-up where the channel supports it',
		'Check for updates above About — downloads new releases from GitHub and installs over the top',
		'Subtle loading line under the guide while the EPG loads',
	];
	List<String> get changelog2251 => [
		'New name throughout the app',
		'Blue app icon',
		'Add IPTV on first start — no Plex needed',
		'Movies and Series Recommended now loads',
		'“Trex — Live TV” removed from Libraries — live TV only lives in Live TV',
		'Live TV source picker: All sources, HOME PC, Trex',
		'New IPTV settings at Settings → Connections → IPTV: connections, turn categories on/off, Show all / Hide all, Refresh playlists, Show catch-up badge',
		'Catch-up badge on guide channels for channels that support it',
		'M3U category filter now works in Live TV and search',
	];
	List<String> get changelog2250 => [
		'First release, based on Plezy 2.25.0',
		'M3U and Xtream Codes import: Add connection → M3U / Xtream Codes',
		'Live TV from IPTV in the Live TV section; movies and series in the Library',
		'Country/region filter on each connection\'s edit screen',
	];
	List<String> get changelog2272 => [
		'Settings → IPTV has a new "Connection refusals" row: every time the provider refuses a request, the app now records what it answered — the status, the response headers and the first bit of the response body — so the cause can be read off the phone instead of guessed at',
		'Nothing about the refusal itself changed — same banner, same retries; this only writes down what the app already saw. No usernames or passwords are ever stored in the log',
	];
	List<String> get changelog2273 => [
		'Zapping and retuning now wait for the old stream to finish closing before opening the next one — on a one-connection line the old stream used to stay counted while the new one opened, which the provider reads as two streams at once and blocks the account for',
		'A refused stream is never retried any more — it goes straight to the access-denied message instead of re-opening again and again, which reads as an attack. A busy line (458) can still retry once, after waiting',
		'Catalog, guide and search-index work now waits until nothing is playing, and a guide row scrolled away stops its fetch instead of finishing unobserved',
		'After a refusal the app waits five minutes before asking the provider again, instead of re-probing it on every return to the app',
	];
	List<String> get changelog2274 => [
		'Browsing a stale catalog no longer re-downloads it on its own — the refresh now goes through the weekly catalog sync, so one fetch updates the saved copy, the search index and what you see, and a partial answer from the provider can no longer overwrite a good saved list',
		'Search results now come back best match first instead of in the order they were saved, and a short search term can no longer pull thousands of rows into memory at once',
		'The category names now update when the catalog refreshes, instead of staying as they were until the next restart',
	];
	List<String> get changelog2275 => [
		'Typing a search no longer talks to the provider at all — results come from the copy saved on the phone, and only pressing Enter goes online to refresh a section that has not been downloaded yet',
		'Search is much faster now: a common search went from about half a second to about 20 milliseconds, and an exact title like Game of Thrones now comes first instead of being cut off by shorter near-matches',
		'When the provider closes a download halfway through, the catalog refresh tries once more before giving up — only for a manual refresh or an Enter search, never in the background',
		'The wait after each keystroke is now 100 milliseconds instead of 500, so results start appearing almost as you type',
	];
	List<String> get changelog2277 => [
		'The catalog now refreshes itself in the background once a week, so search stays fast without you opening the app — it never runs while you are watching, and it never re-downloads a catalog that is already up to date',
		'Opening the app after it was in the background checks whether the catalog is due for a refresh, and Settings → IPTV now shows when the last background refresh ran and what happened',
	];
	List<String> get changelog2278 => [
		'Movies and episodes you stop partway through now show up in Continue Watching, so you can pick up where you left off instead of starting over',
		'Finishing a movie or episode removes it from Continue Watching, and stopping in the first few seconds doesn\'t add one',
		'Opening a series now takes you to the episode you were watching',
	];
	List<String> get changelog2280 => [
		'Series search works again: when the provider only sends back part of the series list, the app now saves the shows it did get instead of throwing the whole list away, so you can search what it has while it keeps trying for the rest',
		'A half-downloaded series list no longer gets saved as if it were the whole catalog, so one bad download can\'t leave the library half-empty',
		'Categories you turn off are now skipped when the catalog is saved, so they take up no space and never show up in search — what your phone stores is smaller and there is less to search through',
		'Long-pressing a channel in the guide now shows its category, and you can hide or show the whole category from there',
		'Refreshing the catalog no longer says it failed when it kept the shows it already had',
	];
	List<String> get changelog2281 => [
		'Series search now finds shows that were missing: their details sometimes arrive as a list instead of a single value, and the app used to throw those shows away',
		'Movies and live channels get the same protection, so a mistyped detail can no longer drop a title from search',
	];
	List<String> get changelog2282 => [
		'The TV guide no longer loads the whole channel list in one big chunk - it reads it as it arrives, so opening the guide uses far less memory',
		'Picking a day up to a week ahead in the guide now shows its programmes instead of coming up empty',
		'The guide only downloads its big channel list when the quick per-channel lookup has nothing for the channel - it no longer re-downloads in the background for no reason',
		'Old saved guide entries are now cleared out automatically instead of piling up on your phone',
	];
	List<String> get changelog2283 => [
		'Turning a group back on now brings its channels and shows back right away, instead of leaving them missing until the next catalog sync',
		'The groups screen now counts groups instead of categories, and each row says its count covers Live TV, Movies and TV Series',
		'Show all now turns every group back on, including ones too small to have their own switch',
		'When a search comes up empty because a group is turned off, it now names the group',
	];
	List<String> get changelog2284 => [
		'The TV guide is back to one block per hour when a channel has no guide data, so you can pick a single hour to watch from the start on channels that offer catch-up',
		'Channels with no guide data no longer show one big block for the whole guide window',
	];
	List<String> get changelog2285 => [
		'When the TV guide can\'t reach the guide data, it now says so with a retry button instead of showing empty hour blocks all day',
		'Tapping retry on a failed guide row now actually tries again instead of failing instantly for five minutes',
		'The guide no longer gets stuck empty after you watch TV — it reloads once playback stops',
		'Last updated in the guide settings now only changes when guide data actually arrived, and a new Last attempt line shows when it last tried',
	];
	List<String> get changelog2286 => [
		'You can now add your own guide sources in Settings → IPTV → EPG sources — any XMLTV web address, checked when you add it',
		'Long-press a channel in the guide and pick EPG details to see which guide serves it, or assign a guide to it by hand when nothing matches automatically',
		'Channels with no guide are listed in one place, grouped by why — no source, no match, source failed, or not loaded yet — with an Assign button on each',
		'Reload TV details re-fetches the channel list and the guide and reports what loaded',
		'The guide can refresh itself at a time you pick (04:00 by default) and when the channel list changes',
	];
	List<String> get changelog2287 => [
		'The guide now fills in the later days when a channel\'s short guide list runs out — programmes from the full guide show up instead of empty blocks',
		'Channels you\'ve already looked at now pick up a refreshed guide instead of showing yesterday\'s listings until tomorrow',
		'Playlist channels without a guide ID now match the guide by name, so they show programmes instead of nothing',
		'The same programme no longer shows twice in the guide when the guide lists it twice',
	];
	List<String> get changelog2289 => [
		'Reload TV details and Update now now say plainly what happened — if the panel denies access or doesn\'t answer, the report names it, and it names whether the guide feed loaded but matched none of your channels',
		'Reload TV details and Update now show a spinner while they work, so a tap no longer looks dead while the guide loads',
		'Channels stuck with an empty guide from an older version now refetch instead of showing empty blocks forever',
		'The guide shows a banner when the panel denies access or doesn\'t answer, with a retry button',
	];
	List<String> get changelog2288 => [
		'The guide now only keeps the programmes it can show, so it uses less memory while you browse',
		'When a guide source reports it hasn\'t changed, the app skips downloading it again and reuses the copy it already has',
	];
	List<String> get changelog2290 => [
		'The app now only keeps the categories you\'ve switched on in memory and on disk — hidden categories are removed after each download, so the app uses far less memory on phones and TV sticks',
		'Turning a category back on brings its shows back right away when they\'re still saved; when they were removed, the app says so and offers a refresh to bring them back',
		'Favourites and Continue Watching still open for shows in a category you\'ve since switched off',
		'When the phone runs low on memory, the app drops its in-memory catalogues and guide and reloads them from disk instead of being closed',
	];
	List<String> get changelog2294 => [
		'The guide matcher now recognises channels whose names use numbered parts like beIN SPORTS 01, and channels with no ID whose country is known',
		'When a channel name still matches more than one guide channel, the app now picks the one whose name matches exactly, or the copy that actually has programmes showing now',
		'Reload TV details now splits \'matched but no programmes\' into channels the feed declares but never schedules and channels whose programmes fall outside the loaded window, and counts matches across all channels including hidden ones',
		'Each guide row now says whether its programmes came from the quick channel lookup or from the downloaded guide, and the EPG details view says the same',
		'The unmatched sample in Reload TV details now shows one channel per reason instead of the first five in the list',
	];
	List<String> get changelog2293 => [
		'Settings → IPTV has a Catalog mode: Low RAM (the default — only the categories you have turned on are stored) or Instant search (the whole catalog is stored, so search is instant — it uses more memory and a larger cache file)',
		'Switching modes re-syncs the catalog so the lists, the saved cache and search all agree under the new mode',
		'The debug log export also withholds web addresses that appear inside a list of settings, not just on their own',
	];
	List<String> get changelog2292 => [
		'At startup the app now loads the channel list first, then movies and series one at a time, instead of all three at once — the startup memory spike is much smaller on phones and TV sticks',
		'When the phone is already low on memory at startup, movies and series are skipped and load later when you open them, instead of pushing the app toward being closed',
		'Settings → Logs has an Export debug file button: one file with all settings, logs, errors and app info, with server addresses and passwords kept out of it',
		'The channel, movie and series lists are now read from their saved files inside the background worker instead of being copied through in full first',
	];
	List<String> get changelog2291 => [
		'The guide now matches channels by their display names as well as their channel IDs, and ignores quality tags like HD and country prefixes like US - when comparing names',
		'When a name matches more than one guide channel, the app no longer guesses — it says so, and you can pick the right one with Assign EPG',
		'Reload TV details now reports how each channel matched and why the rest didn\'t, with a sample of the feed\'s channels and of the channels still without a guide',
		'A feed that loads with no channels, or with no programmes in the loaded window, now says so plainly instead of just reporting no matches',
	];
	List<String> get changelog2276 => [
		'The app no longer waits more than 15 seconds on the startup screen for a slow server to answer — it opens and keeps connecting in the background instead of sitting on the logo',
		'Downloads now show their titles a moment after the app opens, instead of holding the startup screen while each one is looked up',
	];
	List<String> get changelog2371 => [
		'New: the beta guide now lands straight in the guide when you pick Live TV — the remote goes to the guide rows instead of sitting in the side menu. You can also pick where the guide opens in Settings → Live TV: the first channel, or where you left off last time.',
		'Fixed: the mini player no longer uncovers a black box with sound when the picture never arrived — a tune with no real first frame now shows the failed card with a Retry instead. It also waits for the video surface to be ready before it starts, and its watchdog and deadline now wait for the first video packet instead of firing while the channel is still arriving (about 6 seconds on this provider). The preview on a phone also decodes with the picture filter on instead of skipping it, so it looks less blocky.',
		'New: the top info pane\'s description is bigger — 28 px, the same size as the guide text — so you can read it from the couch. And programme cells no longer show the description under the title; Settings → Live TV has a switch to show the episode name or number there instead (off by default, and programmes with no episode name or number show no second line).',
		'Fixed: the startup crash report no longer counts every healthy heartbeat as a blocked screen — it now measures how late each beat really was. The log you send now includes the newest lines instead of the ones from when you opened the Logs screen, and the crash trace now puts the blocked thread first so the next crash names what was stuck. Discover also stops loading the home screen twice at startup, and reloads after coming back to the app now wait for the first frame.',
		'Fixed: the long-press description box on the Logs screen now uses the Android system keyboard, so you can voice type the description on the TV instead of the app\'s own keyboard.',
		'New: opening Live TV the first time is quicker — the guide paints first and the programme listings warm up after it, instead of holding the first screen while they load.',
	];
	List<String> get changelog2372 => [
		'Fixed: the app no longer crashes on startup on the older Fire TV Stick (Android 9) — the downloads code touched a system feature that only exists on Android 10 and up, so the app died seconds after opening, every time. Every part of it is now guarded on older Android, and downloads, backup exports and debug-log saves on the Stick go to the shared Downloads folder when storage permission is granted, or the app folder when it isn\'t. Nothing changes on Android 10 and up.',
		'Fixed: the launcher icon is the original one again, with normal padding — the bigger Fire TV tile mark from 1.6.45 filled the whole icon edge to edge on phones and other launchers. The Fire TV tile itself is still to be figured out.',
	];
	List<String> get changelog2379t1 => [
		'New (TEST BUILD ONLY — not the 1.6.60 ship build): the \'Mini-player engine\' choice gains two more methods to try — libVLC and GSY (IJK kernel) — alongside ExoPlayer (SurfaceView, Flutter Texture, TextureView) and fvp. It takes effect on the next channel you tune, so each method can be tried on your own TV.',
		'Note: GSY only appears on 64-bit ARM devices (phone and Quest) — the Fire Stick and Streamer do not list it, because its video library is not built for them.',
		'Note: libVLC and GSY cannot hand their player to fullscreen the way ExoPlayer can — going fullscreen from one of those previews starts the channel again on the big player instead of carrying the preview over.',
		'Note: libVLC sends only the User-Agent header, and GSY has no tunnel-proxy setting in this build — if a channel plays on ExoPlayer or fvp but not on libVLC or GSY, the log will say which one it was.',
		'Note: this test build is bigger than the ship build on purpose — the extra video libraries add tens of megabytes per device — and it will never be offered as an update to the ship build.',
	];
	List<String> get changelog2379 => [
		'New: Settings → Live TV now has a \'Mini-player engine\' choice — the small preview can play on ExoPlayer through a SurfaceView (as before), a Flutter Texture, a TextureView, or fvp. It takes effect on the next channel you tune, so each method can be tried on your own TV.',
		'Fixed: the preview now records how it presents — the frame count at the first frame and again 5 and 10 seconds later, plus what its video output really is at the moment it shows the picture, instead of blank values — so the next black preview with sound leaves evidence instead of a single frame count.',
		'Note: fvp is skipped on phones running Android 16 or newer (a known crash in its video library on those phones) and falls back to ExoPlayer instead — it still runs on the TV Stick and Streamer.',
		'Note: going fullscreen from the preview and coming back keeps the same stream playing — switching to fullscreen and back no longer starts the channel again.',
		'Note: the Texture and TextureView methods show the preview as a normal part of the guide — it scrolls with the guide instead of sitting in a separate layer behind it.',
		'Note: the subtitle font is now a small Latin-only set instead of the full 14.7 MB font, to make room for the new preview methods — subtitles in Chinese, Japanese or Korean will show missing glyphs instead of those characters.',
	];
	List<String> get changelog2378 => [
		'New: the small preview player now plays on the platform player instead of the old video engine — a tune that played audio with no video now shows a picture, so the \'Could not start the live channel\' card stops appearing for it.',
		'Fixed: leaving the Live TV tab now closes the live stream — the preview stops instead of playing on in the background, so a Plex episode opened afterwards starts straight away instead of waiting on the stuck preview.',
		'New: holding Back in Live TV now jumps to the big player for the channel that\'s playing — no need to find the channel in the guide again. A quick press of Back works exactly as before.',
		'Fixed: resuming a Plex episode no longer freezes — the resume seek now works instead of failing and replaying the same stuck spot.',
	];
	List<String> get changelog2377 => [
		'Fixed: a live channel that stops mid-programme now tries to reconnect — up to two times — instead of sitting on a finished screen. While it reconnects you see \'Reconnecting…\', and if it still can\'t come back it tells you the stream was interrupted.',
		'Fixed: the small preview player now waits for the picture to settle before showing it, and no longer mistakes a screen resize for a first frame — the black preview with sound should be gone.',
		'Fixed: coming back to the app after a long time away no longer freezes it — the reconnection work after a resume is now spread out instead of all firing at once, and servers that just answered aren\'t probed again.',
		'Fixed: guide rows now show the programmes for the hours on screen — a saved channel match that has no programmes in those hours is re-matched to one that does, and matches for channels that vanished from the guide are cleared.',
		'Fixed: pictures from a dead image host are no longer requested over and over — a failed picture is remembered for a while and the tile shows its placeholder straight away instead of waiting on another timeout.',
		'Improved: the freeze and crash reports now say more about what the app was doing — which screen thread was stuck, and how long the app had been away before it came back.',
	];
	List<String> get changelog2376 => [
		'Fixed: the guide now fills almost instantly when you open it — a warm start serves the saved guide right away instead of waiting for a fresh download.',
		'Fixed: Update now no longer re-downloads the guide minutes after it was just loaded.',
		'Fixed: guide rows no longer show \'Guide couldn\'t load\' while the programme feed is still loading — they wait and fill in when it lands.',
		'Fixed: more channels now show guide data, with a new name-word match for channels that have no guide id.',
		'Fixed: the guide fills faster on Fire TV Stick, with more guide requests running at once.',
		'Fixed: coming back to the guide no longer reloads everything from scratch.',
	];
	List<String> get changelog2375 => [
		'Fixed: the guide no longer freezes while it rebuilds the channel list or reloads the programme guide — the heavy work is chunked, and the channel list survives a memory-pressure trim instead of being rebuilt from scratch.',
		'Fixed: when the programme feed has just failed, the guide stops grinding through every channel and waits instead of logging the same failure fifty times.',
		'Fixed: the category menu no longer opens under the status bar — All categories is tappable again.',
		'Added: a Live TV filter on the search screen, so a search can be narrowed to live channels only.',
		'Added: a favorite button on the channel detail screen — it adds the channel to the Favorites category.',
	];
	List<String> get changelog2374 => [
		'Fixed: the Reload Guide button in the guide now really reloads the guide — it checks the provider with one request instead of trusting an old refusal, then reloads the guide from the saved data, so the rows fill in again.',
		'Fixed: when the provider is still refusing the guide, Reload Guide now says so on screen instead of silently doing nothing.',
	];
	List<String> get changelog2373 => [
		'Fixed: the mini player no longer shows a black picture with sound when the first frame never really arrived — it now waits for a real frame before uncovering, instead of trusting a restart that only meant the video output changed.',
		'Fixed: a tiny shift of the preview box no longer tears the picture down mid-tune — the preview rectangle stays put until the first frame has shown.',
		'Fixed: the mini player now waits until the video surface has settled before it starts, and the log you send names which check failed when it was not ready.',
		'Fixed: on the channels that retry with the other video output, the subtitle bar no longer sits on top of the picture — it hides when the picture is drawn by the graphics output.',
		'Removed: the "Mini-player uses ExoPlayer" switch in Settings → Live TV is gone — that preview never worked on this provider, and the usual player is the only preview now.',
	];
}

// Path: serverSelection
class Translations$serverSelection$en {
	Translations$serverSelection$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'No servers found for ${username} (${email})'
	String noServersFoundForAccount({required Object username, required Object email}) => 'No servers found for ${username} (${email})';

	/// en: 'Failed to load servers: ${error}'
	String failedToLoadServers({required Object error}) => 'Failed to load servers: ${error}';

	/// en: 'No usable servers were found on this account'
	String get noValidServers => 'No usable servers were found on this account';
}

// Path: hubDetail
class Translations$hubDetail$en {
	Translations$hubDetail$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Title'
	String get title => 'Title';

	/// en: 'Release Year'
	String get releaseYear => 'Release Year';

	/// en: 'Date Added'
	String get dateAdded => 'Date Added';

	/// en: 'Rating'
	String get rating => 'Rating';

	/// en: 'No items found'
	String get noItemsFound => 'No items found';
}

// Path: logs
class Translations$logs$en {
	Translations$logs$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Clear Logs'
	String get clearLogs => 'Clear Logs';

	/// en: 'Copy Logs'
	String get copyLogs => 'Copy Logs';

	/// en: 'Submit log to GitHub'
	String get uploadLogs => 'Submit log to GitHub';

	/// en: 'Save debug file'
	String get exportDebugDialogTitle => 'Save debug file';

	/// en: 'Last auto-dump'
	String get lastAutoDump => 'Last auto-dump';

	/// en: 'Copy auto-dump path'
	String get copyAutoDumpPath => 'Copy auto-dump path';

	/// en: 'Export debug log'
	String get exportDebugLog => 'Export debug log';

	/// en: 'Saves the full log file with settings, memory and last crash'
	String get exportDebugLogDescription => 'Saves the full log file with settings, memory and last crash';

	/// en: 'Benchmark mode'
	String get benchmarkMode => 'Benchmark mode';

	/// en: 'Record the fixed benchmark journey (startup, guide, search, reload, playback) and write its JSON report next to the debug export. For measuring performance, not everyday use.'
	String get benchmarkModeDescription => 'Record the fixed benchmark journey (startup, guide, search, reload, playback) and write its JSON report next to the debug export. For measuring performance, not everyday use.';

	/// en: 'Storage full — only ${free} free, but this debug file needs about ${needed}. Free at least ${shortfallMb} MB and try again.'
	String storageFullMessage({required Object free, required Object needed, required Object shortfallMb}) => 'Storage full — only ${free} free, but this debug file needs about ${needed}. Free at least ${shortfallMb} MB and try again.';

	/// en: 'Sends your debug log — redacted on this device first — to our GitHub repo as an issue, so it comes to us instead of the app maker's server'
	String get uploadLogsDescription => 'Sends your debug log — redacted on this device first — to our GitHub repo as an issue, so it comes to us instead of the app maker\'s server';

	/// en: 'Long-press to add a description'
	String get uploadLogsLongPressHint => 'Long-press to add a description';

	/// en: 'Describe this log'
	String get uploadDescriptionTitle => 'Describe this log';

	/// en: 'What were you doing, or what should we look for? Your note is sent with the log.'
	String get uploadDescriptionMessage => 'What were you doing, or what should we look for? Your note is sent with the log.';

	/// en: 'e.g. import failed on the Streamer'
	String get uploadDescriptionHint => 'e.g. import failed on the Streamer';

	/// en: 'Copies the newest log lines to the clipboard'
	String get copyLogsDescription => 'Copies the newest log lines to the clipboard';

	/// en: 'Clears the on-screen log buffer'
	String get clearLogsDescription => 'Clears the on-screen log buffer';

	/// en: 'Clear logs?'
	String get clearLogsConfirmTitle => 'Clear logs?';

	/// en: 'This deletes all saved logs and can't be undone.'
	String get clearLogsConfirmMessage => 'This deletes all saved logs and can\'t be undone.';

	/// en: 'Clear logs'
	String get clearLogsConfirm => 'Clear logs';

	/// en: 'Share'
	String get shareAutoDump => 'Share';

	/// en: 'Tap to share the saved file'
	String get autoDumpTapToShare => 'Tap to share the saved file';
}

// Path: startup
class Translations$startup$en {
	Translations$startup$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'PlenTV could not start'
	String get failedTitle => 'PlenTV could not start';

	/// en: 'Something went wrong during startup. The details below identify what failed.'
	String get failedBody => 'Something went wrong during startup. The details below identify what failed.';

	/// en: 'PlenTV's saved settings file is damaged and has to be rebuilt before PlenTV can start. Retrying will not help — choose Repair storage.'
	String get failedBodyRepairable => 'PlenTV\'s saved settings file is damaged and has to be rebuilt before PlenTV can start. Retrying will not help — choose Repair storage.';

	/// en: 'Step'
	String get phaseLabel => 'Step';

	/// en: 'Show details'
	String get showDetails => 'Show details';

	/// en: 'Hide details'
	String get hideDetails => 'Hide details';

	/// en: 'Copy details'
	String get copyDetails => 'Copy details';

	/// en: 'Details copied to clipboard'
	String get detailsCopied => 'Details copied to clipboard';

	/// en: 'Submit details to GitHub'
	String get uploadDetails => 'Submit details to GitHub';

	/// en: 'Repair storage'
	String get repairStorage => 'Repair storage';

	/// en: 'Repair stored data?'
	String get repairTitle => 'Repair stored data?';

	/// en: 'PlenTV's settings file is damaged and cannot be read. Repairing resets every setting to its default.'
	String get repairBodyCommon => 'PlenTV\'s settings file is damaged and cannot be read. Repairing resets every setting to its default.';

	/// en: 'One saved sign-in is damaged and cannot be read. Repairing removes just that one; your other settings are left alone.'
	String get repairBodyOneCredential => 'One saved sign-in is damaged and cannot be read. Repairing removes just that one; your other settings are left alone.';

	/// en: 'Your servers and profiles should stay signed in.'
	String get repairBodySignInsKept => 'Your servers and profiles should stay signed in.';

	/// en: 'The key protecting your saved sign-ins cannot be recovered from this file, so you will have to sign in to every server and profile again. Nothing on your media server is affected.'
	String get repairBodySignInsLost => 'The key protecting your saved sign-ins cannot be recovered from this file, so you will have to sign in to every server and profile again. Nothing on your media server is affected.';

	/// en: 'MDBList and Seerr are stored separately and may or may not survive. PlenTV will tell you exactly what it kept.'
	String get repairBodySessionsUncertain => 'MDBList and Seerr are stored separately and may or may not survive. PlenTV will tell you exactly what it kept.';

	/// en: 'Repair'
	String get repairConfirm => 'Repair';

	/// en: 'Storage repaired'
	String get repairSucceeded => 'Storage repaired';

	/// en: 'Storage repaired — restart required'
	String get repairNeedsRestart => 'Storage repaired — restart required';

	/// en: 'Your data was repaired, but PlenTV has to start fresh before it can use it. Close PlenTV and open it again.'
	String get restartRequiredBody => 'Your data was repaired, but PlenTV has to start fresh before it can use it. Close PlenTV and open it again.';

	/// en: 'Quit PlenTV'
	String get quitPlezTV => 'Quit PlenTV';

	/// en: 'Repair failed'
	String get repairFailed => 'Repair failed';

	/// en: 'Your servers and profiles are still signed in.'
	String get repairKeptSignIns => 'Your servers and profiles are still signed in.';

	/// en: 'The key protecting your saved sign-ins could not be recovered. You will have to sign in to every server and profile again.'
	String get repairLostSignIns => 'The key protecting your saved sign-ins could not be recovered. You will have to sign in to every server and profile again.';

	/// en: 'At least one tracker or Seerr connection was lost and has to be reconnected.'
	String get repairLostSessions => 'At least one tracker or Seerr connection was lost and has to be reconnected.';

	/// en: 'A copy of the damaged file was kept'
	String get backupTitle => 'A copy of the damaged file was kept';

	/// en: 'It contains your sign-in credentials. Do not upload or share it.'
	String get backupWarning => 'It contains your sign-in credentials. Do not upload or share it.';

	/// en: 'Delete copy'
	String get deleteBackup => 'Delete copy';

	/// en: 'Copy deleted.'
	String get backupDeleted => 'Copy deleted.';

	/// en: 'PlenTV failed to start last time'
	String get previousFailureTitle => 'PlenTV failed to start last time';

	/// en: 'Survival mode — only live TV, search, favourites and playback load at startup.'
	String get survivalModeBanner => 'Survival mode — only live TV, search, favourites and playback load at startup.';

	/// en: 'Load more'
	String get survivalModeLoadMore => 'Load more';
}

// Path: licenses
class Translations$licenses$en {
	Translations$licenses$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Related Packages'
	String get relatedPackages => 'Related Packages';

	/// en: 'License'
	String get license => 'License';

	/// en: 'License ${number}'
	String licenseNumber({required Object number}) => 'License ${number}';

	/// en: '${count} licenses'
	String licensesCount({required Object count}) => '${count} licenses';
}

// Path: navigation
class Translations$navigation$en {
	Translations$navigation$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Libraries'
	String get libraries => 'Libraries';

	/// en: 'Downloads'
	String get downloads => 'Downloads';

	/// en: 'Live TV'
	String get liveTv => 'Live TV';

	/// en: 'Explore'
	String get explore => 'Explore';

	/// en: 'Accounts'
	String get accounts => 'Accounts';
}

// Path: explore
class Translations$explore$en {
	Translations$explore$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Explore'
	String get title => 'Explore';

	/// en: 'Select source'
	String get selectSource => 'Select source';

	late final Translations$explore$rows$en rows = Translations$explore$rows$en.internal(_root);
	late final Translations$explore$status$en status = Translations$explore$status$en.internal(_root);

	/// en: '(one) {${n} episode} (other) {${n} episodes}'
	String episodeCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} episode',
		other: '${n} episodes',
	);

	/// en: 'Cast'
	String get cast => 'Cast';

	/// en: 'Add to Watchlist'
	String get addToWatchlist => 'Add to Watchlist';

	/// en: 'Remove from Watchlist'
	String get removeFromWatchlist => 'Remove from Watchlist';

	/// en: 'Search this title'
	String get searchThisTitle => 'Search this title';

	/// en: 'Added to watchlist'
	String get addedToWatchlist => 'Added to watchlist';

	/// en: 'Removed from watchlist'
	String get removedFromWatchlist => 'Removed from watchlist';

	/// en: 'Couldn't update watchlist'
	String get watchlistUpdateFailed => 'Couldn\'t update watchlist';

	/// en: 'Couldn't match this item to a watchlist'
	String get watchlistNoMatch => 'Couldn\'t match this item to a watchlist';

	/// en: 'Not in your library'
	String get notInLibrary => 'Not in your library';

	/// en: 'In these libraries'
	String get inTheseLibraries => 'In these libraries';

	/// en: 'Checking your library...'
	String get checkingLibrary => 'Checking your library...';

	/// en: '(one) {Couldn't check ${n} server} (other) {Couldn't check ${n} servers}'
	String libraryCheckFailed({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Couldn\'t check ${n} server',
		other: 'Couldn\'t check ${n} servers',
	);

	/// en: 'Nothing here yet'
	String get emptyTitle => 'Nothing here yet';

	/// en: 'Rows from ${source} will appear here once they have content.'
	String emptyMessage({required Object source}) => 'Rows from ${source} will appear here once they have content.';

	/// en: 'Search ${source}'
	String searchHint({required Object source}) => 'Search ${source}';

	/// en: 'No results for "${query}"'
	String searchEmpty({required Object query}) => 'No results for "${query}"';

	/// en: 'Search for movies and shows on ${source}.'
	String searchPrompt({required Object source}) => 'Search for movies and shows on ${source}.';

	/// en: 'Search failed. Check your connection and try again.'
	String get searchFailed => 'Search failed. Check your connection and try again.';

	late final Translations$explore$badge$en badge = Translations$explore$badge$en.internal(_root);
	late final Translations$explore$stats$en stats = Translations$explore$stats$en.internal(_root);
	late final Translations$explore$season$en season = Translations$explore$season$en.internal(_root);
	late final Translations$explore$format$en format = Translations$explore$format$en.internal(_root);
	late final Translations$explore$sourceMaterial$en sourceMaterial = Translations$explore$sourceMaterial$en.internal(_root);
	late final Translations$explore$creditRole$en creditRole = Translations$explore$creditRole$en.internal(_root);
	late final Translations$explore$relation$en relation = Translations$explore$relation$en.internal(_root);

	/// en: 'Airs ${day} at ${time}'
	String broadcast({required Object day, required Object time}) => 'Airs ${day} at ${time}';

	/// en: 'Airs ${day} at ${time} ${timezone}'
	String broadcastWithZone({required Object day, required Object time, required Object timezone}) => 'Airs ${day} at ${time} ${timezone}';

	late final Translations$explore$detail$en detail = Translations$explore$detail$en.internal(_root);

	/// en: '(one) {${n} result} (other) {${n} results}'
	String totalResults({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} result',
		other: '${n} results',
	);
}

// Path: liveTv
class Translations$liveTv$en {
	Translations$liveTv$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Live TV'
	String get title => 'Live TV';

	/// en: 'Choose which servers show Live TV, and which tab opens first'
	String get settingsDescription => 'Choose which servers show Live TV, and which tab opens first';

	/// en: 'Turn a server off to hide its channels from the guide. Its libraries are not affected.'
	String get settingsHint => 'Turn a server off to hide its channels from the guide. Its libraries are not affected.';

	/// en: 'No Live TV servers connected'
	String get settingsEmpty => 'No Live TV servers connected';

	/// en: 'Connect a server with Live TV to see it here.'
	String get settingsEmptyHint => 'Connect a server with Live TV to see it here.';

	/// en: 'Live TV from ${server}'
	String fromServer({required Object server}) => 'Live TV from ${server}';

	/// en: 'Guide'
	String get guide => 'Guide';

	/// en: 'No channels available'
	String get noChannels => 'No channels available';

	/// en: 'No DVR configured on any server'
	String get noDvr => 'No DVR configured on any server';

	/// en: 'Live TV server is not available.'
	String get serverUnavailable => 'Live TV server is not available.';

	/// en: 'Live TV server is not connected.'
	String get serverNotConnected => 'Live TV server is not connected.';

	/// en: 'No program data available'
	String get noPrograms => 'No program data available';

	/// en: 'No information available'
	String get noInformationAvailable => 'No information available';

	/// en: 'Live stream failed'
	String get liveStreamFailed => 'Live stream failed';

	/// en: 'Unknown Program'
	String get unknownProgram => 'Unknown Program';

	/// en: 'Unknown'
	String get unknownHub => 'Unknown';

	/// en: 'Unknown error'
	String get unknownError => 'Unknown error';

	/// en: 'Channel ${number}'
	String channelNumber({required Object number}) => 'Channel ${number}';

	/// en: 'Unknown channel'
	String get unknownChannel => 'Unknown channel';

	/// en: 'LIVE'
	String get live => 'LIVE';

	/// en: 'NEW'
	String get premiereBadge => 'NEW';

	/// en: 'Reload Guide'
	String get reloadGuide => 'Reload Guide';

	/// en: 'This channel needs software decoding (${codec}) — it may stutter on this TV'
	String softwareDecodeWarning({required Object codec}) => 'This channel needs software decoding (${codec}) — it may stutter on this TV';

	/// en: 'this codec'
	String get softwareDecodeUnknownCodec => 'this codec';

	/// en: 'The TV guide is out of date — it has not updated in over a day.'
	String get staleFeedBanner => 'The TV guide is out of date — it has not updated in over a day.';

	/// en: 'Reload guide'
	String get staleFeedReload => 'Reload guide';

	/// en: 'Loading guide…'
	String get loadingGuide => 'Loading guide…';

	/// en: 'Guide couldn't load — tap to retry'
	String get guideLoadFailed => 'Guide couldn\'t load — tap to retry';

	/// en: 'Search Guide'
	String get searchGuide => 'Search Guide';

	/// en: 'Search channels & programs'
	String get searchHint => 'Search channels & programs';

	/// en: 'No matches for "${query}"'
	String searchNoResults({required Object query}) => 'No matches for "${query}"';

	/// en: 'That channel isn't in the guide any more — try refreshing it.'
	String get searchJumpNotFound => 'That channel isn\'t in the guide any more — try refreshing it.';

	late final Translations$liveTv$cableBox$en cableBox = Translations$liveTv$cableBox$en.internal(_root);

	/// en: 'Channels'
	String get channelsSection => 'Channels';

	/// en: 'Programs'
	String get programsSection => 'Programs';

	/// en: 'Now'
	String get now => 'Now';

	/// en: 'Today'
	String get today => 'Today';

	/// en: 'Tomorrow'
	String get tomorrow => 'Tomorrow';

	/// en: 'Yesterday'
	String get yesterday => 'Yesterday';

	/// en: 'Midnight'
	String get midnight => 'Midnight';

	/// en: 'Overnight'
	String get overnight => 'Overnight';

	/// en: 'Morning'
	String get morning => 'Morning';

	/// en: 'Daytime'
	String get daytime => 'Daytime';

	/// en: 'Evening'
	String get evening => 'Evening';

	/// en: 'Late Night'
	String get lateNight => 'Late Night';

	/// en: 'What's On'
	String get whatsOn => 'What\'s On';

	/// en: 'Watch Channel'
	String get watchChannel => 'Watch Channel';

	/// en: 'Favorites'
	String get favorites => 'Favorites';

	/// en: 'Reorder Favorites'
	String get reorderFavorites => 'Reorder Favorites';

	/// en: 'No favorite channels'
	String get noFavoriteChannels => 'No favorite channels';

	/// en: 'Show all channels, then long-press a channel to add it to your favorites.'
	String get noFavoriteChannelsHint => 'Show all channels, then long-press a channel to add it to your favorites.';

	/// en: 'Show All Channels'
	String get showAllChannels => 'Show All Channels';

	/// en: 'All categories'
	String get allCategories => 'All categories';

	/// en: 'No channels in this category'
	String get noChannelsInCategory => 'No channels in this category';

	/// en: 'This category has no channels in the guide right now. Pick another category, or turn more categories on in IPTV settings.'
	String get noChannelsInCategoryHint => 'This category has no channels in the guide right now. Pick another category, or turn more categories on in IPTV settings.';

	/// en: 'Show all categories'
	String get showAllCategories => 'Show all categories';

	/// en: 'Hide channel'
	String get hideChannel => 'Hide channel';

	/// en: 'Category: ${name}'
	String channelCategory({required Object name}) => 'Category: ${name}';

	/// en: 'Hide category'
	String get hideCategory => 'Hide category';

	/// en: 'Show category'
	String get showCategory => 'Show category';

	/// en: 'Unhide'
	String get unhide => 'Unhide';

	/// en: 'All channels hidden'
	String get allChannelsHidden => 'All channels hidden';

	/// en: 'You hid every channel in this guide. Unhide them to see the guide again.'
	String get allChannelsHiddenHint => 'You hid every channel in this guide. Unhide them to see the guide again.';

	/// en: 'Unhide all'
	String get unhideAllChannels => 'Unhide all';

	/// en: 'Could not load favorites. Check your connection and try again.'
	String get favoritesLoadFailed => 'Could not load favorites. Check your connection and try again.';

	/// en: 'Could not update favorites. Check your connection and try again.'
	String get favoritesUpdateFailed => 'Could not update favorites. Check your connection and try again.';

	/// en: 'Join Session in Progress'
	String get joinSession => 'Join Session in Progress';

	/// en: 'Watch from start (${minutes} min ago)'
	String watchFromStart({required Object minutes}) => 'Watch from start (${minutes} min ago)';

	/// en: 'Start from beginning'
	String get startFromBeginning => 'Start from beginning';

	/// en: 'Watch Live'
	String get watchLive => 'Watch Live';

	/// en: 'Go to Live'
	String get goToLive => 'Go to Live';

	/// en: 'Record'
	String get record => 'Record';

	/// en: 'Record Episode'
	String get recordEpisode => 'Record Episode';

	/// en: 'Record Series'
	String get recordSeries => 'Record Series';

	/// en: 'Record Options'
	String get recordOptions => 'Record Options';

	/// en: 'Save to'
	String get saveTo => 'Save to';

	/// en: 'Recordings'
	String get recordings => 'Recordings';

	/// en: 'Scheduled'
	String get scheduledRecordings => 'Scheduled';

	/// en: 'Recording Rules'
	String get recordingRules => 'Recording Rules';

	/// en: 'Nothing scheduled to record'
	String get noScheduledRecordings => 'Nothing scheduled to record';

	/// en: 'Manage recording'
	String get manageRecording => 'Manage recording';

	/// en: 'Cancel recording'
	String get cancelRecording => 'Cancel recording';

	/// en: 'Cancel this recording?'
	String get cancelRecordingTitle => 'Cancel this recording?';

	/// en: '${title} will no longer be recorded.'
	String cancelRecordingMessage({required Object title}) => '${title} will no longer be recorded.';

	/// en: 'Delete rule'
	String get deleteRule => 'Delete rule';

	/// en: 'Delete recording rule?'
	String get deleteRuleTitle => 'Delete recording rule?';

	/// en: 'Future episodes of ${title} will not be recorded.'
	String deleteRuleMessage({required Object title}) => 'Future episodes of ${title} will not be recorded.';

	/// en: 'Recording scheduled'
	String get recordingScheduled => 'Recording scheduled';

	/// en: 'This program is already scheduled'
	String get alreadyScheduled => 'This program is already scheduled';

	/// en: 'DVR settings require an admin account'
	String get dvrAdminRequired => 'DVR settings require an admin account';

	/// en: 'Couldn't schedule recording'
	String get recordingFailed => 'Couldn\'t schedule recording';

	/// en: 'Couldn't determine recording library'
	String get recordingTargetMissing => 'Couldn\'t determine recording library';

	/// en: 'Recording not available for this program'
	String get recordNotAvailable => 'Recording not available for this program';

	/// en: 'Recording canceled'
	String get recordingCancelled => 'Recording canceled';

	/// en: 'Recording rule deleted'
	String get recordingRuleDeleted => 'Recording rule deleted';

	/// en: 'Re-evaluate rules'
	String get processRecordingRules => 'Re-evaluate rules';

	/// en: 'Recording now'
	String get recordingInProgress => 'Recording now';

	/// en: '${count} scheduled'
	String recordingsCount({required Object count}) => '${count} scheduled';

	/// en: 'Edit rule'
	String get editRule => 'Edit rule';

	/// en: 'Edit'
	String get editRuleAction => 'Edit';

	/// en: 'Recording rule updated'
	String get recordingRuleUpdated => 'Recording rule updated';

	/// en: 'Guide refresh requested'
	String get guideReloadRequested => 'Guide refresh requested';

	/// en: 'Couldn't refresh the guide'
	String get guideReloadFailed => 'Couldn\'t refresh the guide';

	/// en: 'The provider refused the guide right now — showing the saved guide. Try again later.'
	String get guideReloadRefused => 'The provider refused the guide right now — showing the saved guide. Try again later.';

	/// en: 'Rule re-evaluation requested'
	String get rulesProcessRequested => 'Rule re-evaluation requested';

	/// en: 'Couldn't re-evaluate recording rules'
	String get rulesProcessFailed => 'Couldn\'t re-evaluate recording rules';

	/// en: 'Record show'
	String get recordShow => 'Record show';

	late final Translations$liveTv$recordSettings$en recordSettings = Translations$liveTv$recordSettings$en.internal(_root);

	/// en: 'Starting in ${minutes} min'
	String startingInMinutes({required Object minutes}) => 'Starting in ${minutes} min';

	/// en: '${day} at ${time}'
	String dayAtTime({required Object day, required Object time}) => '${day} at ${time}';

	/// en: '${product} returned invalid Live TV playback data'
	String invalidPlaybackData({required Object product}) => '${product} returned invalid Live TV playback data';

	/// en: 'Could not start the live channel'
	String get failedToStartChannel => 'Could not start the live channel';

	/// en: 'Could not build the stream URL'
	String get failedToBuildStreamUrl => 'Could not build the stream URL';

	/// en: 'Couldn't start the channel: ${reason}'
	String playbackStartFailed({required Object reason}) => 'Couldn\'t start the channel: ${reason}';

	/// en: 'Couldn't switch channel: ${reason}'
	String channelSwitchFailed({required Object reason}) => 'Couldn\'t switch channel: ${reason}';

	/// en: 'Source'
	String get source => 'Source';

	/// en: 'All sources'
	String get allSources => 'All sources';

	/// en: 'No channels loaded from ${name}'
	String noChannelsFromSource({required Object name}) => 'No channels loaded from ${name}';

	/// en: 'The playlist may still be loading, or the provider did not return any channels. Try reloading the guide.'
	String get noChannelsFromSourceHint => 'The playlist may still be loading, or the provider did not return any channels. Try reloading the guide.';
}

// Path: collections
class Translations$collections$en {
	Translations$collections$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Collections'
	String get title => 'Collections';

	/// en: 'Collection'
	String get collection => 'Collection';

	/// en: 'Collection is empty'
	String get empty => 'Collection is empty';

	/// en: 'Delete Collection'
	String get deleteCollection => 'Delete Collection';

	/// en: 'Delete "${title}"? This can't be undone.'
	String deleteConfirm({required Object title}) => 'Delete "${title}"? This can\'t be undone.';

	/// en: 'Collection deleted'
	String get deleted => 'Collection deleted';

	/// en: 'Failed to delete collection'
	String get deleteFailed => 'Failed to delete collection';

	/// en: 'Failed to delete collection: ${error}'
	String deleteFailedWithError({required Object error}) => 'Failed to delete collection: ${error}';

	/// en: 'Select Collection'
	String get selectCollection => 'Select Collection';

	/// en: 'Collection Name'
	String get collectionName => 'Collection Name';

	/// en: 'Enter collection name'
	String get enterCollectionName => 'Enter collection name';

	/// en: 'Added to collection'
	String get addedToCollection => 'Added to collection';

	/// en: 'Failed to add to collection'
	String get errorAddingToCollection => 'Failed to add to collection';

	/// en: 'Collection created'
	String get created => 'Collection created';

	/// en: 'Remove from collection'
	String get removeFromCollection => 'Remove from collection';

	/// en: 'Remove "${title}" from this collection?'
	String removeFromCollectionConfirm({required Object title}) => 'Remove "${title}" from this collection?';

	/// en: 'Removed from collection'
	String get removedFromCollection => 'Removed from collection';

	/// en: 'Failed to remove from collection'
	String get removeFromCollectionFailed => 'Failed to remove from collection';

	/// en: 'Error removing from collection: ${error}'
	String removeFromCollectionError({required Object error}) => 'Error removing from collection: ${error}';

	/// en: 'Search collections...'
	String get searchCollections => 'Search collections...';
}

// Path: playlists
class Translations$playlists$en {
	Translations$playlists$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Playlists'
	String get title => 'Playlists';

	/// en: 'Playlist'
	String get playlist => 'Playlist';

	/// en: 'No playlists found'
	String get noPlaylists => 'No playlists found';

	/// en: 'Create Playlist'
	String get create => 'Create Playlist';

	/// en: 'Playlist Name'
	String get playlistName => 'Playlist Name';

	/// en: 'Enter playlist name'
	String get enterPlaylistName => 'Enter playlist name';

	/// en: 'Delete Playlist'
	String get delete => 'Delete Playlist';

	/// en: 'Remove from Playlist'
	String get removeItem => 'Remove from Playlist';

	/// en: 'Smart Playlist'
	String get smartPlaylist => 'Smart Playlist';

	/// en: '${count} items'
	String itemCount({required Object count}) => '${count} items';

	/// en: '1 item'
	String get oneItem => '1 item';

	/// en: 'This playlist is empty'
	String get emptyPlaylist => 'This playlist is empty';

	/// en: 'Delete Playlist?'
	String get deleteConfirm => 'Delete Playlist?';

	/// en: 'Are you sure you want to delete "${name}"?'
	String deleteMessage({required Object name}) => 'Are you sure you want to delete "${name}"?';

	/// en: 'Playlist created'
	String get created => 'Playlist created';

	/// en: 'Playlist deleted'
	String get deleted => 'Playlist deleted';

	/// en: 'Added to playlist'
	String get itemAdded => 'Added to playlist';

	/// en: 'Removed from playlist'
	String get itemRemoved => 'Removed from playlist';

	/// en: 'Select Playlist'
	String get selectPlaylist => 'Select Playlist';

	/// en: 'Search playlists...'
	String get searchPlaylists => 'Search playlists...';

	/// en: 'Failed to create playlist'
	String get errorCreating => 'Failed to create playlist';

	/// en: 'Failed to delete playlist'
	String get errorDeleting => 'Failed to delete playlist';

	/// en: 'Failed to load playlists'
	String get errorLoading => 'Failed to load playlists';

	/// en: 'Failed to add to playlist'
	String get errorAdding => 'Failed to add to playlist';

	/// en: 'Failed to reorder playlist item'
	String get errorReordering => 'Failed to reorder playlist item';

	/// en: 'Failed to remove from playlist'
	String get errorRemoving => 'Failed to remove from playlist';
}

// Path: music
class Translations$music$en {
	Translations$music$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Go to album'
	String get goToAlbum => 'Go to album';

	/// en: 'Go to artist'
	String get goToArtist => 'Go to artist';

	/// en: 'Instant Mix'
	String get instantMix => 'Instant Mix';

	/// en: 'Play next'
	String get playNext => 'Play next';

	/// en: 'Add to queue'
	String get addToQueue => 'Add to queue';

	/// en: 'Disc ${n}'
	String discNumber({required Object n}) => 'Disc ${n}';

	/// en: '(one) {${n} track} (other) {${n} tracks}'
	String trackCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} track',
		other: '${n} tracks',
	);

	/// en: 'Now Playing'
	String get nowPlaying => 'Now Playing';

	/// en: 'Playing from ${title}'
	String playingFrom({required Object title}) => 'Playing from ${title}';

	/// en: 'Queue'
	String get queue => 'Queue';

	/// en: 'Clear queue'
	String get clearQueue => 'Clear queue';

	/// en: 'Lyrics'
	String get lyrics => 'Lyrics';

	/// en: 'No lyrics available'
	String get noLyrics => 'No lyrics available';

	/// en: 'Sleep timer'
	String get sleepTimer => 'Sleep timer';

	/// en: 'End of track'
	String get sleepTimerEndOfTrack => 'End of track';

	/// en: '${n} minutes'
	String sleepTimerMinutes({required Object n}) => '${n} minutes';

	/// en: 'Stop playback'
	String get stopPlayback => 'Stop playback';

	/// en: 'Previous track'
	String get previousTrack => 'Previous track';

	/// en: 'Next track'
	String get nextTrack => 'Next track';

	/// en: 'Repeat'
	String get repeat => 'Repeat';

	/// en: 'Repeat all'
	String get repeatAll => 'Repeat all';

	/// en: 'Repeat one'
	String get repeatOne => 'Repeat one';

	/// en: 'No server is available for an instant mix'
	String get instantMixNoServer => 'No server is available for an instant mix';

	/// en: 'Failed to load the instant mix'
	String get instantMixFailed => 'Failed to load the instant mix';

	/// en: 'The instant mix came back with no tracks'
	String get instantMixEmpty => 'The instant mix came back with no tracks';

	/// en: 'No audio URL is available for ${track}'
	String noAudioUrl({required Object track}) => 'No audio URL is available for ${track}';

	late final Translations$music$discography$en discography = Translations$music$discography$en.internal(_root);
}

// Path: watchTogether
class Translations$watchTogether$en {
	Translations$watchTogether$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Watch Together'
	String get title => 'Watch Together';

	/// en: 'Watch content in sync with friends and family'
	String get description => 'Watch content in sync with friends and family';

	/// en: 'Create Room'
	String get createRoom => 'Create Room';

	/// en: 'Creating room...'
	String get creatingRoom => 'Creating room...';

	/// en: 'Join Room'
	String get joinRoom => 'Join Room';

	/// en: 'Joining room...'
	String get joiningRoom => 'Joining room...';

	/// en: 'Connecting...'
	String get connecting => 'Connecting...';

	/// en: 'Rooms use the public Open Watch Party relays.'
	String get relayPublic => 'Rooms use the public Open Watch Party relays.';

	/// en: 'Rooms use your relay at ${url}.'
	String relayCustom({required Object url}) => 'Rooms use your relay at ${url}.';

	/// en: 'Recent Rooms'
	String get recentRooms => 'Recent Rooms';

	/// en: 'Room actions'
	String get roomActions => 'Room actions';

	/// en: 'Rename Room'
	String get renameRoom => 'Rename Room';

	/// en: 'Remove'
	String get removeRoom => 'Remove';

	/// en: 'Enter the 6-character code from the host.'
	String get enterRoomCode => 'Enter the 6-character code from the host.';

	/// en: 'Room Code'
	String get roomCode => 'Room Code';

	/// en: 'Paste'
	String get paste => 'Paste';

	/// en: 'The clipboard doesn't contain a room code'
	String get noCodeInClipboard => 'The clipboard doesn\'t contain a room code';

	/// en: 'Copy Code'
	String get copyCode => 'Copy Code';

	/// en: 'Room code copied'
	String get codeCopied => 'Room code copied';

	/// en: 'Share Invite'
	String get shareInvite => 'Share Invite';

	/// en: 'Invite copied. Paste it into a message.'
	String get inviteCopied => 'Invite copied. Paste it into a message.';

	/// en: 'Join my Watch Together room in PlenTV: open Watch Together, choose Join Room and enter ${code}.'
	String inviteMessage({required Object code}) => 'Join my Watch Together room in PlenTV: open Watch Together, choose Join Room and enter ${code}.';

	/// en: 'Open Watch Together session controls'
	String get openSessionControls => 'Open Watch Together session controls';

	/// en: 'Reconnecting...'
	String get reconnecting => 'Reconnecting...';

	/// en: 'The connection dropped. You rejoin the room automatically.'
	String get reconnectingDescription => 'The connection dropped. You rejoin the room automatically.';

	/// en: 'Connected'
	String get connected => 'Connected';

	/// en: 'Disconnected'
	String get disconnected => 'Disconnected';

	/// en: 'You are the host'
	String get youAreHost => 'You are the host';

	/// en: 'Hosted by ${name}'
	String hostedBy({required Object name}) => 'Hosted by ${name}';

	/// en: 'Host controls playback'
	String get hostControlsPlayback => 'Host controls playback';

	/// en: 'Anyone can control playback'
	String get anyoneCanControl => 'Anyone can control playback';

	/// en: 'Room locked'
	String get roomLocked => 'Room locked';

	/// en: 'Now Playing'
	String get nowPlaying => 'Now Playing';

	/// en: 'Nothing playing'
	String get nothingPlaying => 'Nothing playing';

	/// en: 'Play something from any library to share it with the room.'
	String get nothingPlayingHost => 'Play something from any library to share it with the room.';

	/// en: 'When the host plays something, it opens here.'
	String get nothingPlayingGuest => 'When the host plays something, it opens here.';

	/// en: 'This video has no catalogue match, so only people with access to the same server can play it.'
	String get notShareable => 'This video has no catalogue match, so only people with access to the same server can play it.';

	/// en: 'Looking for this video in your libraries...'
	String get searching => 'Looking for this video in your libraries...';

	/// en: 'Your copy'
	String get yourCopy => 'Your copy';

	/// en: 'You're sharing your copy'
	String get sharingYourCopy => 'You\'re sharing your copy';

	/// en: 'Playing your copy, ${difference}'
	String playingOtherLength({required Object difference}) => 'Playing your copy, ${difference}';

	/// en: 'Your Copy Is a Different Length'
	String get mismatchTitle => 'Your Copy Is a Different Length';

	/// en: 'Your closest copy is ${difference} than the room's video. It may be another cut or version.'
	String mismatchDescription({required Object difference}) => 'Your closest copy is ${difference} than the room\'s video. It may be another cut or version.';

	/// en: 'Play Anyway'
	String get playAnyway => 'Play Anyway';

	/// en: 'Choose Another Copy'
	String get chooseAnotherCopy => 'Choose Another Copy';

	/// en: 'Don't Play'
	String get dontPlay => 'Don\'t Play';

	/// en: 'You don't have this video'
	String get unavailableTitle => 'You don\'t have this video';

	/// en: 'PlenTV couldn't find it in your libraries. Pick a copy yourself or search again.'
	String get unavailableDescription => 'PlenTV couldn\'t find it in your libraries. Pick a copy yourself or search again.';

	/// en: 'Choose a Copy'
	String get chooseCopy => 'Choose a Copy';

	/// en: 'Search Again'
	String get searchAgain => 'Search Again';

	/// en: 'No copies found in your libraries.'
	String get noCandidates => 'No copies found in your libraries.';

	/// en: 'Couldn't play this copy for the room'
	String get choiceFailed => 'Couldn\'t play this copy for the room';

	/// en: '${duration} longer'
	String lengthLonger({required Object duration}) => '${duration} longer';

	/// en: '${duration} shorter'
	String lengthShorter({required Object duration}) => '${duration} shorter';

	/// en: 'Same length'
	String get lengthSame => 'Same length';

	/// en: 'Length unknown'
	String get lengthUnknown => 'Length unknown';

	/// en: 'Join Current Playback'
	String get joinCurrentPlayback => 'Join Current Playback';

	/// en: 'Jump back into what the host is currently watching'
	String get joinCurrentPlaybackDescription => 'Jump back into what the host is currently watching';

	/// en: 'Stop Video for Everyone'
	String get stopMedia => 'Stop Video for Everyone';

	/// en: 'Sync Offset'
	String get syncOffset => 'Sync Offset';

	/// en: 'Shift your video if it runs ahead of or behind the room.'
	String get syncOffsetDescription => 'Shift your video if it runs ahead of or behind the room.';

	/// en: 'Your copy is ${difference} than the room's video.'
	String offsetHint({required Object difference}) => 'Your copy is ${difference} than the room\'s video.';

	/// en: 'Use ${offset}'
	String applyDifference({required Object offset}) => 'Use ${offset}';

	/// en: '-1 s'
	String get offsetMinusSecond => '-1 s';

	/// en: '-100 ms'
	String get offsetMinusTenth => '-100 ms';

	/// en: '+100 ms'
	String get offsetPlusTenth => '+100 ms';

	/// en: '+1 s'
	String get offsetPlusSecond => '+1 s';

	/// en: 'Participants'
	String get participants => 'Participants';

	/// en: '(one) {${n} participant} (other) {${n} participants}'
	String participantCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} participant',
		other: '${n} participants',
	);

	/// en: 'HOST'
	String get hostBadge => 'HOST';

	/// en: '${name} (You)'
	String nameYou({required Object name}) => '${name} (You)';

	/// en: 'Idle'
	String get playerIdle => 'Idle';

	/// en: 'Loading'
	String get playerLoading => 'Loading';

	/// en: 'Ready'
	String get playerReady => 'Ready';

	/// en: 'Buffering'
	String get playerBuffering => 'Buffering';

	/// en: 'Searching'
	String get matchSearching => 'Searching';

	/// en: 'Has the video'
	String get matchMatched => 'Has the video';

	/// en: 'Different length'
	String get matchMismatched => 'Different length';

	/// en: 'Doesn't have the video'
	String get matchUnavailable => 'Doesn\'t have the video';

	/// en: 'Offset ${offset}'
	String participantOffset({required Object offset}) => 'Offset ${offset}';

	/// en: 'Make host'
	String get makeHost => 'Make host';

	/// en: 'Transfer host?'
	String get makeHostQuestion => 'Transfer host?';

	/// en: '${name} will control playback and drive the session for everyone.'
	String makeHostConfirm({required Object name}) => '${name} will control playback and drive the session for everyone.';

	/// en: 'Transfer'
	String get transfer => 'Transfer';

	/// en: 'Remove from Room'
	String get removeParticipant => 'Remove from Room';

	/// en: 'Remove ${name}?'
	String removeParticipantQuestion({required Object name}) => 'Remove ${name}?';

	/// en: '${name} leaves the room. They can join again with the code unless you lock the room.'
	String removeParticipantConfirm({required Object name}) => '${name} leaves the room. They can join again with the code unless you lock the room.';

	/// en: 'Remove'
	String get remove => 'Remove';

	/// en: 'Room Settings'
	String get roomSettings => 'Room Settings';

	/// en: 'Let Everyone Control Playback'
	String get letEveryoneControl => 'Let Everyone Control Playback';

	/// en: 'Lock Room'
	String get lockRoom => 'Lock Room';

	/// en: 'Nobody new can join'
	String get lockRoomDescription => 'Nobody new can join';

	/// en: 'Leave Room'
	String get leaveRoom => 'Leave Room';

	/// en: 'Leave Room?'
	String get leaveRoomQuestion => 'Leave Room?';

	/// en: 'You can join again with the room code.'
	String get leaveRoomConfirm => 'You can join again with the room code.';

	/// en: 'Leave'
	String get leave => 'Leave';

	/// en: 'End Room'
	String get endRoom => 'End Room';

	/// en: 'End Room?'
	String get endRoomQuestion => 'End Room?';

	/// en: 'This ends the room for everyone.'
	String get endRoomConfirm => 'This ends the room for everyone.';

	/// en: 'End'
	String get end => 'End';

	/// en: 'Playback didn't start'
	String get playBlockedTitle => 'Playback didn\'t start';

	/// en: 'Press play to start watching with the room.'
	String get playBlockedDescription => 'Press play to start watching with the room.';

	late final Translations$watchTogether$notices$en notices = Translations$watchTogether$notices$en.internal(_root);
	late final Translations$watchTogether$ended$en ended = Translations$watchTogether$ended$en.internal(_root);
	late final Translations$watchTogether$errors$en errors = Translations$watchTogether$errors$en.internal(_root);

	/// en: 'Episode ${number}'
	String untitledEpisode({required Object number}) => 'Episode ${number}';
}

// Path: downloads
class Translations$downloads$en {
	Translations$downloads$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Downloads'
	String get title => 'Downloads';

	/// en: 'Manage'
	String get manage => 'Manage';

	/// en: 'TV Shows'
	String get tvShows => 'TV Shows';

	/// en: 'Movies'
	String get movies => 'Movies';

	/// en: 'Music'
	String get music => 'Music';

	/// en: '${count} tracks queued for download'
	String tracksQueued({required Object count}) => '${count} tracks queued for download';

	/// en: 'No downloads yet'
	String get noDownloads => 'No downloads yet';

	/// en: 'Downloaded content will appear here for offline viewing'
	String get noDownloadsDescription => 'Downloaded content will appear here for offline viewing';

	/// en: 'Download'
	String get downloadNow => 'Download';

	/// en: 'Delete download'
	String get deleteDownload => 'Delete download';

	/// en: 'Retry download'
	String get retryDownload => 'Retry download';

	/// en: 'Download queued'
	String get downloadQueued => 'Download queued';

	/// en: 'Download resumed'
	String get downloadResumed => 'Download resumed';

	/// en: 'Server error: file may exceed the remote bitrate limit'
	String get serverErrorBitrate => 'Server error: file may exceed the remote bitrate limit';

	/// en: 'Downloads stopped to protect available storage. Free some space or choose another download location, then retry.'
	String get storageFull => 'Downloads stopped to protect available storage. Free some space or choose another download location, then retry.';

	/// en: 'Downloads stopped because available storage could not be checked. Check the download location, then retry.'
	String get storageUnavailable => 'Downloads stopped because available storage could not be checked. Check the download location, then retry.';

	/// en: '${count} episodes queued for download'
	String episodesQueued({required Object count}) => '${count} episodes queued for download';

	/// en: 'Download deleted'
	String get downloadDeleted => 'Download deleted';

	/// en: 'Delete "${title}" from this device?'
	String deleteConfirm({required Object title}) => 'Delete "${title}" from this device?';

	/// en: 'Delete downloads'
	String get deleteCollectionDownloads => 'Delete downloads';

	/// en: 'Delete every download in "${title}" from this device?'
	String deleteCollectionDownloadsConfirm({required Object title}) => 'Delete every download in "${title}" from this device?';

	/// en: 'Downloads deleted'
	String get collectionDownloadsDeleted => 'Downloads deleted';

	/// en: 'Canceled Download'
	String get cancelledDownloadTitle => 'Canceled Download';

	/// en: 'This download was canceled. What would you like to do?'
	String get cancelledDownloadMessage => 'This download was canceled. What would you like to do?';

	/// en: 'All episodes already downloaded'
	String get allEpisodesAlreadyDownloaded => 'All episodes already downloaded';

	/// en: 'Resume download'
	String get resumeDownload => 'Resume download';

	/// en: 'Canceled download'
	String get cancelledDownload => 'Canceled download';

	/// en: '${file} (syncing ${status})'
	String syncingFile({required Object file, required Object status}) => '${file} (syncing ${status})';

	/// en: 'Downloaded ${file} - Click to complete'
	String downloadedFileClickToComplete({required Object file}) => 'Downloaded ${file} - Click to complete';

	/// en: 'Partially downloaded - Click to complete'
	String get partialDownloadClickToComplete => 'Partially downloaded - Click to complete';

	/// en: 'Deleting...'
	String get deleting => 'Deleting...';

	/// en: 'Deleting ${title}... (${current} of ${total})'
	String deletingWithProgress({required Object title, required Object current, required Object total}) => 'Deleting ${title}... (${current} of ${total})';

	/// en: 'Queued'
	String get queuedTooltip => 'Queued';

	/// en: 'Queued ${files}'
	String queuedFilesTooltip({required Object files}) => 'Queued ${files}';

	/// en: 'Downloading...'
	String get downloadingTooltip => 'Downloading...';

	/// en: 'Downloading ${files}'
	String downloadingFilesTooltip({required Object files}) => 'Downloading ${files}';

	/// en: 'No downloads'
	String get noDownloadsTree => 'No downloads';

	/// en: 'Pause all'
	String get pauseAll => 'Pause all';

	/// en: 'Resume all'
	String get resumeAll => 'Resume all';

	/// en: 'Retry all'
	String get retryAll => 'Retry all';

	/// en: 'Retry failed downloads'
	String get retryFailed => 'Retry failed downloads';

	/// en: 'That server is no longer connected — re-add it to retry this download.'
	String get retryServerGone => 'That server is no longer connected — re-add it to retry this download.';

	/// en: 'That server is no longer connected — re-add it to resume this download.'
	String get resumeServerGone => 'That server is no longer connected — re-add it to resume this download.';

	/// en: '(one) {1 download couldn't be retried — its server is no longer connected. Re-add the server to retry it.} (other) {${n} downloads couldn't be retried — their servers are no longer connected. Re-add the servers to retry them.}'
	String retrySkippedNoServer({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 download couldn\'t be retried — its server is no longer connected. Re-add the server to retry it.',
		other: '${n} downloads couldn\'t be retried — their servers are no longer connected. Re-add the servers to retry them.',
	);

	/// en: 'Delete all'
	String get deleteAll => 'Delete all';

	/// en: 'Select Version'
	String get selectVersion => 'Select Version';

	/// en: 'All episodes'
	String get allEpisodes => 'All episodes';

	/// en: 'Unwatched only'
	String get unwatchedOnly => 'Unwatched only';

	/// en: 'Next ${count} unwatched'
	String nextNUnwatched({required Object count}) => 'Next ${count} unwatched';

	/// en: 'Custom amount...'
	String get customAmount => 'Custom amount...';

	/// en: 'Include Specials'
	String get includeSpecials => 'Include Specials';

	/// en: 'How many episodes?'
	String get howManyEpisodes => 'How many episodes?';

	/// en: 'Enter a valid episode count.'
	String get invalidEpisodeCount => 'Enter a valid episode count.';

	/// en: 'Keep synced'
	String get keepSynced => 'Keep synced';

	/// en: 'Download once'
	String get downloadOnce => 'Download once';

	/// en: 'Keep ${count} unwatched'
	String keepNUnwatched({required Object count}) => 'Keep ${count} unwatched';

	/// en: 'Edit sync rule'
	String get editSyncRule => 'Edit sync rule';

	/// en: 'Remove sync rule'
	String get removeSyncRule => 'Remove sync rule';

	/// en: 'Stop syncing "${title}"? Downloaded episodes will be kept.'
	String removeSyncRuleConfirm({required Object title}) => 'Stop syncing "${title}"? Downloaded episodes will be kept.';

	/// en: 'Stop syncing "${title}"?'
	String removeListSyncRuleConfirm({required Object title}) => 'Stop syncing "${title}"?';

	/// en: 'Also delete associated downloads'
	String get deleteSyncRuleDownloads => 'Also delete associated downloads';

	/// en: 'Downloads used by another sync rule or profile will be kept.'
	String get deleteSyncRuleDownloadsDescription => 'Downloads used by another sync rule or profile will be kept.';

	/// en: 'Sync rule created — keeping ${count} unwatched episodes'
	String syncRuleCreated({required Object count}) => 'Sync rule created — keeping ${count} unwatched episodes';

	/// en: 'Sync rule updated'
	String get syncRuleUpdated => 'Sync rule updated';

	/// en: 'Sync rule removed'
	String get syncRuleRemoved => 'Sync rule removed';

	/// en: 'Sync rule and associated downloads removed'
	String get syncRuleAndDownloadsRemoved => 'Sync rule and associated downloads removed';

	/// en: 'Sync rules are currently updating. Try again in a moment.'
	String get syncRuleCleanupBusy => 'Sync rules are currently updating. Try again in a moment.';

	/// en: 'Associated downloads could not be identified safely. Reconnect the server and try again, or remove the rule without deleting downloads.'
	String get syncRuleCleanupUnavailable => 'Associated downloads could not be identified safely. Reconnect the server and try again, or remove the rule without deleting downloads.';

	/// en: 'Synced ${count} new episodes for ${title}'
	String syncedNewEpisodes({required Object count, required Object title}) => 'Synced ${count} new episodes for ${title}';

	/// en: 'Sync rules'
	String get activeSyncRules => 'Sync rules';

	/// en: 'No sync rules'
	String get noSyncRules => 'No sync rules';

	/// en: 'Manage sync'
	String get manageSyncRule => 'Manage sync';

	/// en: 'Episode count'
	String get editEpisodeCount => 'Episode count';

	/// en: 'Sync filter'
	String get editSyncFilter => 'Sync filter';

	/// en: 'Syncing all items'
	String get syncAllItems => 'Syncing all items';

	/// en: 'Syncing unwatched items'
	String get syncUnwatchedItems => 'Syncing unwatched items';

	/// en: 'Server: ${server} • ${status}'
	String syncRuleServerContext({required Object server, required Object status}) => 'Server: ${server} • ${status}';

	/// en: 'Available'
	String get syncRuleAvailable => 'Available';

	/// en: 'Offline'
	String get syncRuleOffline => 'Offline';

	/// en: 'Sign in required'
	String get syncRuleSignInRequired => 'Sign in required';

	/// en: 'Access denied'
	String get syncRuleAccessDenied => 'Access denied';

	/// en: 'Not available for current profile'
	String get syncRuleNotAvailableForProfile => 'Not available for current profile';

	/// en: 'Unknown server'
	String get syncRuleUnknownServer => 'Unknown server';

	/// en: 'Sync rule created'
	String get syncRuleListCreated => 'Sync rule created';

	late final Translations$downloads$backgroundWarning$en backgroundWarning = Translations$downloads$backgroundWarning$en.internal(_root);

	/// en: 'Downloads options'
	String get options => 'Downloads options';

	late final Translations$downloads$groupings$en groupings = Translations$downloads$groupings$en.internal(_root);

	/// en: 'Unknown library'
	String get unknownLibrary => 'Unknown library';

	/// en: 'Unknown Show'
	String get unknownShow => 'Unknown Show';

	/// en: 'Unknown Season'
	String get unknownSeason => 'Unknown Season';

	/// en: 'Unknown Album'
	String get unknownAlbum => 'Unknown Album';

	/// en: '${completed}/${total} completed'
	String completedOfTotal({required Object completed, required Object total}) => '${completed}/${total} completed';

	/// en: 'File not found (404)'
	String get errorFileNotFound => 'File not found (404)';

	/// en: 'Download not allowed by the server (403)'
	String get errorDownloadNotAllowed => 'Download not allowed by the server (403)';

	/// en: 'Download failed'
	String get errorDownloadFailed => 'Download failed';

	/// en: 'Download failed: ${reason}'
	String errorDownloadFailedWithReason({required Object reason}) => 'Download failed: ${reason}';

	/// en: 'Download failed (HTTP ${status})'
	String errorHttpStatus({required Object status}) => 'Download failed (HTTP ${status})';

	/// en: 'Post-processing failed: ${reason}'
	String errorPostProcessing({required Object reason}) => 'Post-processing failed: ${reason}';

	/// en: 'the file could not be saved on this device'
	String get reasonFileNotSaved => 'the file could not be saved on this device';

	/// en: 'the partial download could not be resumed'
	String get reasonCannotResume => 'the partial download could not be resumed';

	/// en: 'Paused — this download restarted from the beginning instead of resuming'
	String get pausedCannotResume => 'Paused — this download restarted from the beginning instead of resuming';

	/// en: 'this device is out of storage'
	String get reasonDeviceStorageFull => 'this device is out of storage';

	/// en: 'Downloading...'
	String get notificationDownloading => 'Downloading...';

	/// en: 'Download complete'
	String get notificationComplete => 'Download complete';

	/// en: 'Download paused'
	String get notificationPaused => 'Download paused';
}

// Path: shaders
class Translations$shaders$en {
	Translations$shaders$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Shaders'
	String get title => 'Shaders';

	/// en: 'No video enhancement'
	String get noShaderDescription => 'No video enhancement';

	/// en: 'NVIDIA image scaling for sharper video'
	String get nvscalerDescription => 'NVIDIA image scaling for sharper video';

	/// en: 'Neutral'
	String get artcnnVariantNeutral => 'Neutral';

	/// en: 'Denoise'
	String get artcnnVariantDenoise => 'Denoise';

	/// en: 'Denoise + Sharpen'
	String get artcnnVariantDenoiseSharpen => 'Denoise + Sharpen';

	/// en: 'Fast'
	String get qualityFast => 'Fast';

	/// en: 'High Quality'
	String get qualityHQ => 'High Quality';

	/// en: 'Mode'
	String get mode => 'Mode';

	/// en: 'Import Shader'
	String get importShader => 'Import Shader';

	/// en: 'Custom GLSL shader'
	String get customShaderDescription => 'Custom GLSL shader';

	/// en: 'Shader imported'
	String get shaderImported => 'Shader imported';

	/// en: 'Failed to import shader'
	String get shaderImportFailed => 'Failed to import shader';

	/// en: 'Delete Shader'
	String get deleteShader => 'Delete Shader';

	/// en: 'Delete "${name}"?'
	String deleteShaderConfirm({required Object name}) => 'Delete "${name}"?';
}

// Path: companionRemote
class Translations$companionRemote$en {
	Translations$companionRemote$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Companion Remote'
	String get title => 'Companion Remote';

	/// en: 'Connected to ${name}'
	String connectedTo({required Object name}) => 'Connected to ${name}';

	/// en: 'Unknown Device'
	String get unknownDevice => 'Unknown Device';

	late final Translations$companionRemote$session$en session = Translations$companionRemote$session$en.internal(_root);
	late final Translations$companionRemote$pairing$en pairing = Translations$companionRemote$pairing$en.internal(_root);
	late final Translations$companionRemote$remote$en remote = Translations$companionRemote$remote$en.internal(_root);
	late final Translations$companionRemote$errors$en errors = Translations$companionRemote$errors$en.internal(_root);

	/// en: 'The connection closed before authentication'
	String get closedBeforeAuth => 'The connection closed before authentication';
}

// Path: videoSettings
class Translations$videoSettings$en {
	Translations$videoSettings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Playback Speed'
	String get playbackSpeed => 'Playback Speed';

	/// en: 'Normal'
	String get normalSpeed => 'Normal';

	/// en: 'Active (${duration})'
	String sleepTimerActive({required Object duration}) => 'Active (${duration})';

	/// en: 'Zoom'
	String get zoom => 'Zoom';

	/// en: 'Sleep Timer'
	String get sleepTimer => 'Sleep Timer';

	/// en: 'Audio Sync'
	String get audioSync => 'Audio Sync';

	/// en: 'Subtitle Sync'
	String get subtitleSync => 'Subtitle Sync';

	/// en: 'HDR'
	String get hdr => 'HDR';

	/// en: 'HDR isn't available here — this desktop compositor or video output can't carry it.'
	String get hdrUnsupported => 'HDR isn\'t available here — this desktop compositor or video output can\'t carry it.';

	/// en: 'HDR Tone Mapping'
	String get hdrToneMapping => 'HDR Tone Mapping';

	/// en: 'Compositor'
	String get hdrToneMappingCompositor => 'Compositor';

	/// en: 'Pass the source's HDR metadata through and let the desktop compositor map it.'
	String get hdrToneMappingCompositorDescription => 'Pass the source\'s HDR metadata through and let the desktop compositor map it.';

	/// en: 'Player'
	String get hdrToneMappingPlayer => 'Player';

	/// en: 'Map to the display's peak brightness in the player, then tell the compositor the result.'
	String get hdrToneMappingPlayerDescription => 'Map to the display\'s peak brightness in the player, then tell the compositor the result.';

	/// en: 'Couldn't change HDR tone mapping — the previous mode is still active.'
	String get hdrToneMappingFailed => 'Couldn\'t change HDR tone mapping — the previous mode is still active.';

	/// en: 'Audio Output'
	String get audioOutput => 'Audio Output';

	/// en: 'Performance Overlay'
	String get performanceOverlay => 'Performance Overlay';

	/// en: 'Dolby Atmos'
	String get audioOutputDolbyAtmos => 'Dolby Atmos';

	/// en: 'Dolby Audio'
	String get audioOutputDolbyAudio => 'Dolby Audio';

	/// en: 'Surround'
	String get audioOutputSurround => 'Surround';

	/// en: 'Spatial Audio'
	String get audioOutputSpatial => 'Spatial Audio';

	/// en: 'Stereo'
	String get audioOutputStereo => 'Stereo';

	/// en: 'Normalize Loudness'
	String get audioNormalization => 'Normalize Loudness';

	/// en: 'Decodes audio to PCM; passthrough is off while this is on'
	String get audioNormalizationDisablesPassthrough => 'Decodes audio to PCM; passthrough is off while this is on';
}

// Path: performanceOverlay
class Translations$performanceOverlay$en {
	Translations$performanceOverlay$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Color'
	String get color => 'Color';

	/// en: 'Performance'
	String get performance => 'Performance';

	/// en: 'Buffer'
	String get buffer => 'Buffer';

	/// en: 'App'
	String get app => 'App';

	/// en: 'Decoder'
	String get decoder => 'Decoder';

	/// en: 'Raw Decoder'
	String get rawDecoder => 'Raw Decoder';

	/// en: 'Tunneling'
	String get tunneling => 'Tunneling';

	/// en: 'Passthrough'
	String get passthrough => 'Passthrough';

	/// en: 'Aspect'
	String get aspect => 'Aspect';

	/// en: 'Rotation'
	String get rotation => 'Rotation';

	/// en: 'DV Source'
	String get dvSource => 'DV Source';

	/// en: 'DV Path'
	String get dvPath => 'DV Path';

	/// en: 'Dolby Vision decoder'
	String get dvRouteDecoder => 'Dolby Vision decoder';

	/// en: 'Dolby Vision decoder (P7→8.1)'
	String get dvRouteDecoderP81 => 'Dolby Vision decoder (P7→8.1)';

	/// en: 'Base layer'
	String get dvRouteBaseLayer => 'Base layer';

	/// en: 'HDR10 base layer'
	String get dvRouteBaseLayerHdr10 => 'HDR10 base layer';

	/// en: 'HLG base layer'
	String get dvRouteBaseLayerHlg => 'HLG base layer';

	/// en: 'SDR base layer'
	String get dvRouteBaseLayerSdr => 'SDR base layer';

	/// en: 'RPU reshaped (gpu-next)'
	String get dvRouteReshaped => 'RPU reshaped (gpu-next)';

	/// en: 'P7 Conv'
	String get p7Conversion => 'P7 Conv';

	/// en: 'Sample Rate'
	String get sampleRate => 'Sample Rate';

	/// en: 'Pixel Fmt'
	String get pixelFormat => 'Pixel Fmt';

	/// en: 'HW Fmt'
	String get hwFormat => 'HW Fmt';

	/// en: 'Matrix'
	String get matrix => 'Matrix';

	/// en: 'Primaries'
	String get primaries => 'Primaries';

	/// en: 'Transfer'
	String get transfer => 'Transfer';

	/// en: 'Render FPS'
	String get renderFps => 'Render FPS';

	/// en: 'Display FPS'
	String get displayFps => 'Display FPS';

	/// en: 'A/V Sync'
	String get avSync => 'A/V Sync';

	/// en: 'Dropped'
	String get dropped => 'Dropped';

	/// en: 'DV RPUs'
	String get dvRpus => 'DV RPUs';

	/// en: 'DV RPU Avg'
	String get dvRpuAverage => 'DV RPU Avg';

	/// en: 'DV Sample Avg'
	String get dvSampleAverage => 'DV Sample Avg';

	/// en: 'Max Luma'
	String get maxLuma => 'Max Luma';

	/// en: 'Min Luma'
	String get minLuma => 'Min Luma';

	/// en: 'MaxCLL'
	String get maxCll => 'MaxCLL';

	/// en: 'MaxFALL'
	String get maxFall => 'MaxFALL';

	/// en: 'Cache Used'
	String get cacheUsed => 'Cache Used';

	/// en: 'Cache Limit'
	String get cacheLimit => 'Cache Limit';

	/// en: 'Speed'
	String get speed => 'Speed';

	/// en: 'Player'
	String get player => 'Player';

	/// en: 'Play Method'
	String get playMethod => 'Play Method';

	/// en: 'Memory'
	String get memory => 'Memory';

	/// en: 'UI FPS'
	String get uiFps => 'UI FPS';

	/// en: 'FPS'
	String get fps => 'FPS';

	/// en: 'Android HW'
	String get decoderAndroidHw => 'Android HW';

	/// en: 'NVIDIA HW'
	String get decoderNvidiaHw => 'NVIDIA HW';

	/// en: 'Qualcomm HW'
	String get decoderQualcommHw => 'Qualcomm HW';

	/// en: 'MediaTek HW'
	String get decoderMediatekHw => 'MediaTek HW';

	/// en: 'Exynos HW'
	String get decoderExynosHw => 'Exynos HW';

	/// en: 'Software'
	String get decoderSoftware => 'Software';

	/// en: 'Hardware'
	String get decoderHardware => 'Hardware';

	/// en: 'Active'
	String get tunnelingActive => 'Active';

	/// en: '${converted} (${failures} failed)'
	String dvRpuFailed({required Object converted, required Object failures}) => '${converted} (${failures} failed)';
}

// Path: externalPlayer
class Translations$externalPlayer$en {
	Translations$externalPlayer$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'External Player'
	String get title => 'External Player';

	/// en: 'Use External Player'
	String get useExternalPlayer => 'Use External Player';

	/// en: 'Open videos in another app'
	String get useExternalPlayerDescription => 'Open videos in another app';

	/// en: 'Select Player'
	String get selectPlayer => 'Select Player';

	/// en: 'Custom Players'
	String get customPlayers => 'Custom Players';

	/// en: 'System Default'
	String get systemDefault => 'System Default';

	/// en: 'Add Custom Player'
	String get addCustomPlayer => 'Add Custom Player';

	/// en: 'Player Name'
	String get playerName => 'Player Name';

	/// en: 'My Player'
	String get playerNameHint => 'My Player';

	/// en: 'Enter a name'
	String get playerNameRequired => 'Enter a name';

	/// en: 'Enter a value'
	String get playerValueRequired => 'Enter a value';

	/// en: 'Command'
	String get playerCommand => 'Command';

	/// en: 'Package Name'
	String get playerPackage => 'Package Name';

	/// en: 'URL Scheme'
	String get playerUrlScheme => 'URL Scheme';

	/// en: 'Off'
	String get off => 'Off';

	/// en: 'Failed to open external player'
	String get launchFailed => 'Failed to open external player';

	/// en: '${name} is not installed'
	String appNotInstalled({required Object name}) => '${name} is not installed';

	/// en: 'Play in External Player'
	String get playInExternalPlayer => 'Play in External Player';
}

// Path: metadataEdit
class Translations$metadataEdit$en {
	Translations$metadataEdit$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Edit...'
	String get editMetadata => 'Edit...';

	/// en: 'Edit Metadata'
	String get screenTitle => 'Edit Metadata';

	/// en: 'Basic Info'
	String get basicInfo => 'Basic Info';

	/// en: 'Artwork'
	String get artwork => 'Artwork';

	/// en: 'Advanced Settings'
	String get advancedSettings => 'Advanced Settings';

	/// en: 'Title'
	String get title => 'Title';

	/// en: 'Sort Title'
	String get sortTitle => 'Sort Title';

	/// en: 'Original Title'
	String get originalTitle => 'Original Title';

	/// en: 'Release Date'
	String get releaseDate => 'Release Date';

	/// en: 'Content Rating'
	String get contentRating => 'Content Rating';

	/// en: 'Studio'
	String get studio => 'Studio';

	/// en: 'Tagline'
	String get tagline => 'Tagline';

	/// en: 'Summary'
	String get summary => 'Summary';

	/// en: 'Poster'
	String get poster => 'Poster';

	/// en: 'Background'
	String get background => 'Background';

	/// en: 'Logo'
	String get logo => 'Logo';

	/// en: 'Square Art'
	String get squareArt => 'Square Art';

	/// en: 'Select Poster'
	String get selectPoster => 'Select Poster';

	/// en: 'Select Background'
	String get selectBackground => 'Select Background';

	/// en: 'Select Logo'
	String get selectLogo => 'Select Logo';

	/// en: 'Select Square Art'
	String get selectSquareArt => 'Select Square Art';

	/// en: 'From URL'
	String get fromUrl => 'From URL';

	/// en: 'Upload File'
	String get uploadFile => 'Upload File';

	/// en: 'Enter image URL'
	String get enterImageUrl => 'Enter image URL';

	/// en: 'Image URL'
	String get imageUrl => 'Image URL';

	/// en: 'Metadata updated'
	String get metadataUpdated => 'Metadata updated';

	/// en: 'Failed to update metadata'
	String get metadataUpdateFailed => 'Failed to update metadata';

	/// en: 'Artwork updated'
	String get artworkUpdated => 'Artwork updated';

	/// en: 'Failed to update artwork'
	String get artworkUpdateFailed => 'Failed to update artwork';

	/// en: 'No artwork available'
	String get noArtworkAvailable => 'No artwork available';

	/// en: 'Artwork option ${index}'
	String artworkOption({required Object index}) => 'Artwork option ${index}';

	/// en: 'Artwork option ${index}, selected'
	String selectedArtworkOption({required Object index}) => 'Artwork option ${index}, selected';

	/// en: 'Not set'
	String get notSet => 'Not set';

	/// en: 'Library default'
	String get libraryDefault => 'Library default';

	/// en: 'Account default'
	String get accountDefault => 'Account default';

	/// en: 'Series default'
	String get seriesDefault => 'Series default';

	/// en: 'Episode Sorting'
	String get episodeSorting => 'Episode Sorting';

	/// en: 'Oldest first'
	String get oldestFirst => 'Oldest first';

	/// en: 'Newest first'
	String get newestFirst => 'Newest first';

	/// en: 'Keep'
	String get keep => 'Keep';

	/// en: 'All episodes'
	String get allEpisodes => 'All episodes';

	/// en: '${count} latest episodes'
	String latestEpisodes({required Object count}) => '${count} latest episodes';

	/// en: 'Latest episode'
	String get latestEpisode => 'Latest episode';

	/// en: 'Episodes added in the past ${count} days'
	String episodesAddedPastDays({required Object count}) => 'Episodes added in the past ${count} days';

	/// en: 'Delete Episodes After Playing'
	String get deleteAfterPlaying => 'Delete Episodes After Playing';

	/// en: 'Never'
	String get never => 'Never';

	/// en: 'After a day'
	String get afterADay => 'After a day';

	/// en: 'After a week'
	String get afterAWeek => 'After a week';

	/// en: 'After a month'
	String get afterAMonth => 'After a month';

	/// en: 'On next refresh'
	String get onNextRefresh => 'On next refresh';

	/// en: 'Seasons'
	String get seasons => 'Seasons';

	/// en: 'Show'
	String get show => 'Show';

	/// en: 'Hide'
	String get hide => 'Hide';

	/// en: 'Episode Ordering'
	String get episodeOrdering => 'Episode Ordering';

	/// en: 'The Movie Database (Aired)'
	String get tmdbAiring => 'The Movie Database (Aired)';

	/// en: 'TheTVDB (Aired)'
	String get tvdbAiring => 'TheTVDB (Aired)';

	/// en: 'TheTVDB (Absolute)'
	String get tvdbAbsolute => 'TheTVDB (Absolute)';

	/// en: 'Metadata Language'
	String get metadataLanguage => 'Metadata Language';

	/// en: 'Use Original Title'
	String get useOriginalTitle => 'Use Original Title';

	/// en: 'Preferred Audio Language'
	String get preferredAudioLanguage => 'Preferred Audio Language';

	/// en: 'Preferred Subtitle Language'
	String get preferredSubtitleLanguage => 'Preferred Subtitle Language';

	/// en: 'Auto-Select Subtitle Mode'
	String get subtitleMode => 'Auto-Select Subtitle Mode';

	/// en: 'Manually selected'
	String get manuallySelected => 'Manually selected';

	/// en: 'Shown with foreign audio'
	String get shownWithForeignAudio => 'Shown with foreign audio';

	/// en: 'Always enabled'
	String get alwaysEnabled => 'Always enabled';

	/// en: 'Tags'
	String get tags => 'Tags';

	/// en: 'Add tag'
	String get addTag => 'Add tag';

	/// en: 'Genre'
	String get genre => 'Genre';

	/// en: 'Director'
	String get director => 'Director';

	/// en: 'Writer'
	String get writer => 'Writer';

	/// en: 'Producer'
	String get producer => 'Producer';

	/// en: 'Country'
	String get country => 'Country';

	/// en: 'Collection'
	String get collection => 'Collection';

	/// en: 'Label'
	String get label => 'Label';

	/// en: 'Quick Tag...'
	String get quickTag => 'Quick Tag...';
}

// Path: matchScreen
class Translations$matchScreen$en {
	Translations$matchScreen$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Match...'
	String get match => 'Match...';

	/// en: 'Fix Match...'
	String get fixMatch => 'Fix Match...';

	/// en: 'Unmatch'
	String get unmatch => 'Unmatch';

	/// en: 'Clear this match? Plex treats it as unmatched until rematched.'
	String get unmatchConfirm => 'Clear this match? Plex treats it as unmatched until rematched.';

	/// en: 'Item unmatched'
	String get unmatchSuccess => 'Item unmatched';

	/// en: 'Failed to unmatch item'
	String get unmatchFailed => 'Failed to unmatch item';

	/// en: 'Match applied'
	String get matchApplied => 'Match applied';

	/// en: 'Failed to apply match'
	String get matchFailed => 'Failed to apply match';

	/// en: 'Title'
	String get titleHint => 'Title';

	/// en: 'Year'
	String get yearHint => 'Year';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'No matches found'
	String get noMatchesFound => 'No matches found';
}

// Path: serverTasks
class Translations$serverTasks$en {
	Translations$serverTasks$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Server Tasks'
	String get title => 'Server Tasks';

	/// en: 'Failed to load tasks'
	String get failedToLoad => 'Failed to load tasks';

	/// en: 'No tasks running'
	String get noTasks => 'No tasks running';
}

// Path: seerr
class Translations$seerr$en {
	Translations$seerr$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Seerr'
	String get title => 'Seerr';

	/// en: 'Connect Seerr'
	String get connectTitle => 'Connect Seerr';

	/// en: 'Server URL'
	String get serverUrl => 'Server URL';

	/// en: 'The address of your Seerr instance'
	String get serverUrlHelper => 'The address of your Seerr instance';

	/// en: 'Continue'
	String get checkServer => 'Continue';

	/// en: 'Sign in with Jellyfin'
	String get signInWithJellyfin => 'Sign in with Jellyfin';

	/// en: 'Sign in with Emby'
	String get signInWithEmby => 'Sign in with Emby';

	/// en: 'Use a local account'
	String get signInWithLocal => 'Use a local account';

	/// en: 'Email'
	String get email => 'Email';

	/// en: 'This Seerr instance offers no sign-in method PlenTV supports.'
	String get noSignInMethods => 'This Seerr instance offers no sign-in method PlenTV supports.';

	/// en: 'Instance'
	String get instance => 'Instance';

	/// en: 'Disconnect Seerr?'
	String get disconnectConfirm => 'Disconnect Seerr?';

	/// en: 'PlenTV will forget this Seerr instance. Reconnect any time.'
	String get disconnectConfirmBody => 'PlenTV will forget this Seerr instance. Reconnect any time.';

	/// en: 'Request'
	String get request => 'Request';

	/// en: 'Request in 4K'
	String get request4k => 'Request in 4K';

	/// en: 'Seasons'
	String get seasons => 'Seasons';

	/// en: 'All seasons'
	String get allSeasons => 'All seasons';

	/// en: 'Advanced'
	String get advancedOptions => 'Advanced';

	/// en: 'Destination server'
	String get destinationServer => 'Destination server';

	/// en: 'Quality profile'
	String get qualityProfile => 'Quality profile';

	/// en: 'Root folder'
	String get rootFolder => 'Root folder';

	/// en: 'Language profile'
	String get languageProfile => 'Language profile';

	/// en: 'Tags'
	String get tags => 'Tags';

	/// en: 'No tags'
	String get noTags => 'No tags';

	/// en: '${name} (Default)'
	String defaultOption({required Object name}) => '${name} (Default)';

	/// en: 'This series is an anime.'
	String get animeNote => 'This series is an anime.';

	/// en: 'Request submitted'
	String get requestSubmitted => 'Request submitted';

	/// en: 'Request failed: ${error}'
	String requestFailed({required Object error}) => 'Request failed: ${error}';

	/// en: 'Couldn't load request options'
	String get requestsLoadFailed => 'Couldn\'t load request options';

	/// en: 'Everything is already available or requested.'
	String get nothingToRequest => 'Everything is already available or requested.';

	/// en: 'Available'
	String get statusAvailable => 'Available';

	/// en: 'Partially available'
	String get statusPartiallyAvailable => 'Partially available';

	/// en: 'Requested'
	String get statusRequested => 'Requested';

	/// en: 'Processing'
	String get statusProcessing => 'Processing';

	/// en: 'Blocklisted'
	String get statusBlocklisted => 'Blocklisted';

	/// en: 'Could not reach ${url}: ${error}'
	String couldNotReach({required Object url, required Object error}) => 'Could not reach ${url}: ${error}';

	/// en: 'No Seerr instance at ${url} (HTTP ${status})'
	String noInstanceAtUrl({required Object url, required Object status}) => 'No Seerr instance at ${url} (HTTP ${status})';

	/// en: 'An authenticating reverse proxy (SSO or HTTP auth) answered instead of Seerr. PlenTV cannot sign in through it: let Seerr's /api/v1 path bypass the proxy for this app, or use an address that reaches Seerr directly.'
	String get behindAuthProxy => 'An authenticating reverse proxy (SSO or HTTP auth) answered instead of Seerr. PlenTV cannot sign in through it: let Seerr\'s /api/v1 path bypass the proxy for this app, or use an address that reaches Seerr directly.';

	/// en: 'Enter a server address like https://seerr.example.com'
	String get invalidUrl => 'Enter a server address like https://seerr.example.com';

	/// en: 'This Seerr instance does not support Quick Connect. It needs Seerr 3.4 or newer.'
	String get quickConnectUnsupported => 'This Seerr instance does not support Quick Connect. It needs Seerr 3.4 or newer.';

	/// en: 'This Seerr instance has not completed first-run setup'
	String get notInitialized => 'This Seerr instance has not completed first-run setup';

	/// en: 'No Plex token is available to sign in again'
	String get noPlexTokenForReauth => 'No Plex token is available to sign in again';

	/// en: 'No stored credentials are available to sign in again'
	String get noStoredCredentials => 'No stored credentials are available to sign in again';

	/// en: 'Sign-in was rejected'
	String get signInRejected => 'Sign-in was rejected';

	/// en: 'Seerr did not issue a session cookie'
	String get noSessionCookie => 'Seerr did not issue a session cookie';

	/// en: 'Seerr rejected the new session cookie'
	String get freshCookieRejected => 'Seerr rejected the new session cookie';

	/// en: 'Seerr did not return user information'
	String get noUserInformation => 'Seerr did not return user information';

	/// en: 'The session was rejected after signing in again'
	String get sessionRejectedAfterReauth => 'The session was rejected after signing in again';

	/// en: 'Seerr denied this action: your account no longer has the required permission'
	String get permissionDenied => 'Seerr denied this action: your account no longer has the required permission';

	/// en: 'You no longer have permission to request this'
	String get permissionRevoked => 'You no longer have permission to request this';
}

// Path: services
class Translations$services$en {
	Translations$services$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Services'
	String get title => 'Services';

	/// en: 'Sync watch progress and request new titles.'
	String get hubSubtitle => 'Sync watch progress and request new titles.';

	/// en: 'Integrations'
	String get integrations => 'Integrations';

	/// en: 'Not connected'
	String get notConnected => 'Not connected';

	/// en: 'Connected as @${username}'
	String connectedAs({required Object username}) => 'Connected as @${username}';

	/// en: 'Connected'
	String get connected => 'Connected';

	/// en: 'Track progress automatically'
	String get scrobble => 'Track progress automatically';

	/// en: 'Update your list when you finish an episode or movie.'
	String get scrobbleDescription => 'Update your list when you finish an episode or movie.';

	/// en: 'Disconnect ${service}?'
	String disconnectConfirm({required Object service}) => 'Disconnect ${service}?';

	/// en: 'PlenTV will stop updating ${service}. Reconnect any time.'
	String disconnectConfirmBody({required Object service}) => 'PlenTV will stop updating ${service}. Reconnect any time.';

	/// en: 'Couldn't connect to ${service}. Try again.'
	String connectFailed({required Object service}) => 'Couldn\'t connect to ${service}. Try again.';

	late final Translations$services$names$en names = Translations$services$names$en.internal(_root);
	late final Translations$services$deviceCode$en deviceCode = Translations$services$deviceCode$en.internal(_root);
	late final Translations$services$pendingAuth$en pendingAuth = Translations$services$pendingAuth$en.internal(_root);
	late final Translations$services$libraryFilter$en libraryFilter = Translations$services$libraryFilter$en.internal(_root);
}

// Path: addServer
class Translations$addServer$en {
	Translations$addServer$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Add ${product} server'
	String addMediaBrowserTitle({required Object product}) => 'Add ${product} server';

	/// en: 'Server URLs'
	String get serverUrls => 'Server URLs';

	/// en: 'Multiple URLs allowed, separated by commas.'
	String get serverUrlsHelper => 'Multiple URLs allowed, separated by commas.';

	/// en: 'Find server'
	String get findServer => 'Find server';

	/// en: 'Looking for local ${product} servers...'
	String searchingLocalMediaBrowserServers({required Object product}) => 'Looking for local ${product} servers...';

	/// en: 'Local ${product} servers'
	String localMediaBrowserServers({required Object product}) => 'Local ${product} servers';

	/// en: 'Username'
	String get username => 'Username';

	/// en: 'Password'
	String get password => 'Password';

	/// en: 'Sign in'
	String get signIn => 'Sign in';

	/// en: 'Change'
	String get change => 'Change';

	/// en: 'Required'
	String get required => 'Required';

	/// en: 'Could not reach the server: ${error}'
	String couldNotReachServer({required Object error}) => 'Could not reach the server: ${error}';

	/// en: 'Sign-in failed: ${error}'
	String signInFailed({required Object error}) => 'Sign-in failed: ${error}';

	/// en: 'Quick Connect failed: ${error}'
	String quickConnectFailed({required Object error}) => 'Quick Connect failed: ${error}';

	/// en: 'Sign in with Plex'
	String get addPlexTitle => 'Sign in with Plex';

	/// en: 'PIN expired before sign-in. Please try again.'
	String get pinExpired => 'PIN expired before sign-in. Please try again.';

	/// en: 'Failed to register account: ${error}'
	String failedToRegisterAccount({required Object error}) => 'Failed to register account: ${error}';

	/// en: 'Enter your ${product} server URL'
	String enterMediaBrowserUrlError({required Object product}) => 'Enter your ${product} server URL';

	/// en: 'Add connection'
	String get addConnectionTitle => 'Add connection';

	/// en: 'Add to ${name}'
	String addConnectionTitleScoped({required Object name}) => 'Add to ${name}';

	/// en: 'Sign in with Plex'
	String get signInWithPlexCard => 'Sign in with Plex';

	/// en: 'Authorize this device. Shared servers are added.'
	String get signInWithPlexCardSubtitle => 'Authorize this device. Shared servers are added.';

	/// en: 'Authorize a Plex account. Home users become profiles.'
	String get signInWithPlexCardSubtitleScoped => 'Authorize a Plex account. Home users become profiles.';

	/// en: 'Connect to ${product}'
	String connectToMediaBrowserCard({required Object product}) => 'Connect to ${product}';

	/// en: 'Enter your server URL, username, and password.'
	String get connectToMediaBrowserCardSubtitle => 'Enter your server URL, username, and password.';

	/// en: 'Sign in to your ${product} server. Binds to ${name}.'
	String connectToMediaBrowserCardSubtitleScoped({required Object product, required Object name}) => 'Sign in to your ${product} server. Binds to ${name}.';

	/// en: 'Borrow from another profile'
	String get borrowFromAnotherProfile => 'Borrow from another profile';

	/// en: 'Reuse another profile's connection. PIN-protected profiles require a PIN.'
	String get borrowFromAnotherProfileSubtitle => 'Reuse another profile\'s connection. PIN-protected profiles require a PIN.';

	/// en: 'Invalid username or password'
	String get invalidCredentials => 'Invalid username or password';

	/// en: 'The authentication response was not valid JSON'
	String get authResponseNotJson => 'The authentication response was not valid JSON';

	/// en: 'The sign-in response from the server was incomplete'
	String get authResponseIncomplete => 'The sign-in response from the server was incomplete';

	/// en: 'Quick Connect was rejected by the server'
	String get quickConnectRejected => 'Quick Connect was rejected by the server';

	/// en: 'The Quick Connect response was not valid JSON'
	String get quickConnectNotJson => 'The Quick Connect response was not valid JSON';

	/// en: 'The Quick Connect response is missing a code or secret'
	String get quickConnectMissingFields => 'The Quick Connect response is missing a code or secret';

	/// en: 'Quick Connect polling was rejected by the server'
	String get quickConnectPollRejected => 'Quick Connect polling was rejected by the server';

	/// en: 'The server did not respond in time'
	String get serverTimedOut => 'The server did not respond in time';

	/// en: 'The server response was not valid JSON'
	String get responseNotJson => 'The server response was not valid JSON';

	/// en: 'The response is missing an ID or server name — is this a ${product} server?'
	String responseMissingIdentity({required Object product}) => 'The response is missing an ID or server name — is this a ${product} server?';

	/// en: 'Could not reach the server: ${error}'
	String probeFailed({required Object error}) => 'Could not reach the server: ${error}';

	/// en: 'Enter at least one ${product} server URL'
	String enterAtLeastOneUrl({required Object product}) => 'Enter at least one ${product} server URL';

	/// en: 'No reachable ${product} server was found'
	String noReachableServer({required Object product}) => 'No reachable ${product} server was found';

	/// en: 'These URLs point to different ${product} servers'
	String urlsPointToDifferentServers({required Object product}) => 'These URLs point to different ${product} servers';

	/// en: 'This URL does not match the ${product} server'
	String urlDoesNotMatchServer({required Object product}) => 'This URL does not match the ${product} server';

	/// en: 'The server redirected to an unsupported URL'
	String get redirectUnsupported => 'The server redirected to an unsupported URL';

	/// en: 'The server redirected to a different host. Enter the final ${product} URL directly.'
	String redirectDifferentHost({required Object product}) => 'The server redirected to a different host. Enter the final ${product} URL directly.';

	/// en: 'The server redirected from HTTPS to an insecure URL'
	String get redirectInsecure => 'The server redirected from HTTPS to an insecure URL';

	/// en: 'The server redirected to an unsupported URL. Enter the final ${product} URL directly.'
	String redirectUnsupportedEnterFinal({required Object product}) => 'The server redirected to an unsupported URL. Enter the final ${product} URL directly.';

	/// en: 'Add M3U playlist'
	String get addM3uTitle => 'Add M3U playlist';

	/// en: 'Add Xtream Codes'
	String get addXtreamTitle => 'Add Xtream Codes';

	/// en: 'Connect to M3U'
	String get connectToM3uCard => 'Connect to M3U';

	/// en: 'Import a playlist URL.'
	String get connectToM3uCardSubtitle => 'Import a playlist URL.';

	/// en: 'Connect to Xtream Codes'
	String get connectToXtreamCard => 'Connect to Xtream Codes';

	/// en: 'Enter your server URL, username, and password.'
	String get connectToXtreamCardSubtitle => 'Enter your server URL, username, and password.';

	/// en: 'Library name'
	String get libraryName => 'Library name';

	/// en: 'This name becomes the library's name.'
	String get libraryNameHelper => 'This name becomes the library\'s name.';

	/// en: 'Playlist URL'
	String get playlistUrl => 'Playlist URL';

	/// en: 'EPG URL (optional)'
	String get epgUrl => 'EPG URL (optional)';

	/// en: 'Server URL'
	String get serverUrl => 'Server URL';

	/// en: 'Could not load that playlist. Check the URL and try again.'
	String get m3uProbeFailed => 'Could not load that playlist. Check the URL and try again.';

	/// en: 'That playlist has no channels.'
	String get m3uPlaylistEmpty => 'That playlist has no channels.';

	/// en: 'Enter a valid playlist URL starting with http:// or https://.'
	String get m3uInvalidUrl => 'Enter a valid playlist URL starting with http:// or https://.';

	/// en: 'Could not sign in to that Xtream server. Check the server URL, username, and password.'
	String get xtreamProbeFailed => 'Could not sign in to that Xtream server. Check the server URL, username, and password.';

	/// en: 'Connection already exists'
	String get duplicateConnectionTitle => 'Connection already exists';

	/// en: 'You already have a connection to this server ('${name}', added ${addedDate}). Update it with these details, or add a separate one?'
	String duplicateConnectionMessage({required Object name, required Object addedDate}) => 'You already have a connection to this server (\'${name}\', added ${addedDate}). Update it with these details, or add a separate one?';

	/// en: 'Update existing'
	String get duplicateUpdateExisting => 'Update existing';

	/// en: 'Add separate'
	String get duplicateAddSeparate => 'Add separate';

	/// en: 'The VPN tunnel is still starting. Please wait a moment and try again.'
	String get tunnelStillStarting => 'The VPN tunnel is still starting. Please wait a moment and try again.';

	/// en: 'Add'
	String get addIptv => 'Add';
}

// Path: deepLinks
class Translations$deepLinks$en {
	Translations$deepLinks$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'This PlenTV link isn't valid.'
	String get invalid => 'This PlenTV link isn\'t valid.';

	/// en: 'No profile matches "${profile}".'
	String profileNotFound({required Object profile}) => 'No profile matches "${profile}".';

	/// en: 'Couldn't reach the server for this link.'
	String get serverUnavailable => 'Couldn\'t reach the server for this link.';

	/// en: 'Couldn't find this title in your libraries.'
	String get notFound => 'Couldn\'t find this title in your libraries.';

	/// en: 'This link can't be played.'
	String get unsupportedItem => 'This link can\'t be played.';

	/// en: 'No Live TV server is available for this link.'
	String get noLiveTv => 'No Live TV server is available for this link.';

	/// en: 'Couldn't find channel "${channel}".'
	String channelNotFound({required Object channel}) => 'Couldn\'t find channel "${channel}".';

	/// en: 'Show link'
	String get showLink => 'Show link';

	/// en: 'Show profile link'
	String get showProfileLink => 'Show profile link';

	/// en: 'Link'
	String get dialogTitle => 'Link';

	/// en: 'Opening this link plays the next episode. Add &mode=shuffle to play the show on shuffle.'
	String get showHint => 'Opening this link plays the next episode. Add &mode=shuffle to play the show on shuffle.';

	/// en: 'Opening this link plays the movie.'
	String get movieHint => 'Opening this link plays the movie.';

	/// en: 'Opening this link plays this episode.'
	String get episodeHint => 'Opening this link plays this episode.';

	/// en: 'Opening this link switches to this profile.'
	String get profileHint => 'Opening this link switches to this profile.';

	/// en: 'Open as ${name}'
	String openAsProfile({required Object name}) => 'Open as ${name}';

	/// en: 'Copy'
	String get copy => 'Copy';

	/// en: 'Link copied'
	String get copied => 'Link copied';
}

// Path: iptv
class Translations$iptv$en {
	Translations$iptv$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'IPTV'
	String get title => 'IPTV';

	late final Translations$iptv$favorites$en favorites = Translations$iptv$favorites$en.internal(_root);

	/// en: 'Playlists, channel groups, guide and catch-up'
	String get settingsDescription => 'Playlists, channel groups, guide and catch-up';

	/// en: 'IPTV live TV lives in the Live TV tab. Movies and series live in the Library. Xtream guide data comes from the provider; for M3U, set the EPG URL when you add the playlist.'
	String get intro => 'IPTV live TV lives in the Live TV tab. Movies and series live in the Library. Xtream guide data comes from the provider; for M3U, set the EPG URL when you add the playlist.';

	/// en: 'Connections'
	String get connections => 'Connections';

	/// en: 'Add IPTV connection'
	String get addConnection => 'Add IPTV connection';

	/// en: 'Add an M3U playlist or Xtream Codes account'
	String get addConnectionDescription => 'Add an M3U playlist or Xtream Codes account';

	/// en: 'No IPTV connections yet'
	String get noConnections => 'No IPTV connections yet';

	/// en: 'Add an M3U playlist or Xtream Codes account to watch live TV.'
	String get noConnectionsHint => 'Add an M3U playlist or Xtream Codes account to watch live TV.';

	/// en: 'Remove this connection?'
	String get removeConnectionTitle => 'Remove this connection?';

	/// en: 'Remove '${name}' (added ${addedDate})? Its Live TV channels, movies, series and guide will be gone from every profile, and its downloads will be removed.'
	String removeConnectionMessage({required Object name, required Object addedDate}) => 'Remove \'${name}\' (added ${addedDate})? Its Live TV channels, movies, series and guide will be gone from every profile, and its downloads will be removed.';

	/// en: 'The other '${name}' connection will keep working.'
	String removeConnectionOtherKeepsWorking({required Object name}) => 'The other \'${name}\' connection will keep working.';

	/// en: 'Live TV will be empty until you add a service again.'
	String get removeConnectionLastIptv => 'Live TV will be empty until you add a service again.';

	/// en: 'Remove connection'
	String get removeConnectionButton => 'Remove connection';

	/// en: 'Stop playback before removing this connection.'
	String get removeConnectionBlockedPlaying => 'Stop playback before removing this connection.';

	/// en: ''${name}' removed.'
	String removeConnectionRemoved({required Object name}) => '\'${name}\' removed.';

	/// en: 'Couldn't remove '${name}' — try again.'
	String removeConnectionFailed({required Object name}) => 'Couldn\'t remove \'${name}\' — try again.';

	/// en: 'Removing '${name}''
	String removeConnectionProgressTitle({required Object name}) => 'Removing \'${name}\'';

	/// en: 'Stopping the service…'
	String get removeConnectionProgressStopping => 'Stopping the service…';

	/// en: 'Removing the connection…'
	String get removeConnectionProgressRemoving => 'Removing the connection…';

	/// en: 'Clearing search…'
	String get removeConnectionProgressSearch => 'Clearing search…';

	/// en: 'Clearing saved catalog…'
	String get removeConnectionProgressCatalog => 'Clearing saved catalog…';

	/// en: 'Clearing guide…'
	String get removeConnectionProgressGuide => 'Clearing guide…';

	/// en: 'Clearing favorites…'
	String get removeConnectionProgressFavorites => 'Clearing favorites…';

	/// en: 'Releasing downloads…'
	String get removeConnectionProgressDownloads => 'Releasing downloads…';

	/// en: 'Session expired'
	String get sessionExpired => 'Session expired';

	/// en: '${count} categories off'
	String categoriesOff({required Object count}) => '${count} categories off';

	/// en: 'All categories on'
	String get categoriesAllOn => 'All categories on';

	/// en: 'Playlist'
	String get playlist => 'Playlist';

	/// en: 'Refresh playlists'
	String get refreshPlaylists => 'Refresh playlists';

	/// en: 'Re-fetch channels, movies and series from your providers'
	String get refreshPlaylistsDescription => 'Re-fetch channels, movies and series from your providers';

	/// en: 'Playlists refreshed'
	String get refreshDone => 'Playlists refreshed';

	/// en: 'Catalog sync interval'
	String get catalogSyncInterval => 'Catalog sync interval';

	/// en: 'Once a week'
	String get catalogSyncWeekly => 'Once a week';

	/// en: 'Background sync'
	String get backgroundSync => 'Background sync';

	/// en: 'Never run'
	String get backgroundSyncNever => 'Never run';

	/// en: 'Last run ${date}'
	String backgroundSyncLastRun({required Object date}) => 'Last run ${date}';

	/// en: 'All catalogs synced'
	String get backgroundSyncAllSynced => 'All catalogs synced';

	/// en: '${synced} synced · ${failed} failed'
	String backgroundSyncPartial({required Object synced, required Object failed}) => '${synced} synced · ${failed} failed';

	/// en: 'Skipped — a stream was playing'
	String get backgroundSyncSkippedPlaying => 'Skipped — a stream was playing';

	/// en: 'Skipped — a sync was already running'
	String get backgroundSyncSkippedRunning => 'Skipped — a sync was already running';

	/// en: 'Skipped — connections could not be read'
	String get backgroundSyncSkippedLoad => 'Skipped — connections could not be read';

	/// en: 'Partial feed download — will resume on next reload'
	String get epgPartialFeedWillResume => 'Partial feed download — will resume on next reload';

	/// en: 'Downloading feed — ${received} received…'
	String epgFeedProgressNoTotal({required Object received}) => 'Downloading feed — ${received} received…';

	/// en: 'Downloading feed — ${received} of ${total} (${percent}%)'
	String epgFeedProgressWithTotal({required Object received, required Object total, required Object percent}) => 'Downloading feed — ${received} of ${total} (${percent}%)';

	/// en: 'Re-download the whole catalog?'
	String get catalogRedownloadConfirmTitle => 'Re-download the whole catalog?';

	/// en: 'Switching catalog mode downloads the full catalog again — about 1.5 GB on mobile data. You will see progress for each part, and you can cancel.'
	String get catalogRedownloadConfirmCellular => 'Switching catalog mode downloads the full catalog again — about 1.5 GB on mobile data. You will see progress for each part, and you can cancel.';

	/// en: 'Switching catalog mode downloads the full catalog again — about 1.5 GB. You will see progress for each part, and you can cancel.'
	String get catalogRedownloadConfirm => 'Switching catalog mode downloads the full catalog again — about 1.5 GB. You will see progress for each part, and you can cancel.';

	/// en: 'Re-download'
	String get catalogRedownloadConfirmAction => 'Re-download';

	/// en: '${name}: panel unreachable on this network'
	String panelUnreachableTitle({required Object name}) => '${name}: panel unreachable on this network';

	/// en: 'Skipped the health check since ${when} — the panel did not answer on ${network}. It will be tried again automatically after 24 hours, or tap Retry to try now.'
	String panelUnreachableBody({required Object when, required Object network}) => 'Skipped the health check since ${when} — the panel did not answer on ${network}. It will be tried again automatically after 24 hours, or tap Retry to try now.';

	/// en: 'Low-end mode'
	String get lowEndMode => 'Low-end mode';

	/// en: 'On — tap to restore your previous settings.'
	String get lowEndModeOn => 'On — tap to restore your previous settings.';

	/// en: 'Applies the low-end defaults in one tap: Low RAM catalog, 1-day guide, reduced effects.'
	String get lowEndModeOff => 'Applies the low-end defaults in one tap: Low RAM catalog, 1-day guide, reduced effects.';

	/// en: 'Last sync failed — the panel did not answer.'
	String get lastSyncFailedNoAnswer => 'Last sync failed — the panel did not answer.';

	/// en: 'Last sync failed — the panel returned an error.'
	String get lastSyncFailedError => 'Last sync failed — the panel returned an error.';

	/// en: 'On this low-memory device the catalog only syncs when you tap Sync now, so it can be out of date.'
	String get survivalSyncNote => 'On this low-memory device the catalog only syncs when you tap Sync now, so it can be out of date.';

	/// en: 'skipped — low-memory device'
	String get syncSkippedLowMemory => 'skipped — low-memory device';

	/// en: 'Series follows shortly'
	String get syncDeferredSeries => 'Series follows shortly';

	/// en: 'Storage full'
	String get syncSkippedStorageFull => 'Storage full';

	/// en: 'Sync skipped — storage almost full. Free some space and it will run at the next scheduled time.'
	String get syncSkippedStorageFullDetail => 'Sync skipped — storage almost full. Free some space and it will run at the next scheduled time.';

	/// en: 'Sync incomplete — will finish on Wi-Fi'
	String get backgroundSyncMeteredDeferred => 'Sync incomplete — will finish on Wi-Fi';

	/// en: 'Wi-Fi only for large downloads'
	String get largeDownloadsWifiOnly => 'Wi-Fi only for large downloads';

	/// en: 'Large downloads (guide feed, catalog sync) wait for Wi-Fi instead of using mobile data'
	String get largeDownloadsWifiOnlyDescription => 'Large downloads (guide feed, catalog sync) wait for Wi-Fi instead of using mobile data';

	/// en: 'Pause downloads while watching'
	String get pauseDownloadsWhileWatching => 'Pause downloads while watching';

	/// en: 'IPTV downloads pause while a stream is playing and carry on when it stops. Off means downloads keep running while you watch'
	String get pauseDownloadsWhileWatchingDescription => 'IPTV downloads pause while a stream is playing and carry on when it stops. Off means downloads keep running while you watch';

	/// en: 'Download run timeout'
	String get downloadRunTimeout => 'Download run timeout';

	/// en: 'One download run may transfer for ${minutes} minutes before it pauses and picks up where it left off. Longer runs need fewer pauses on slow connections; a change applies to downloads started after it'
	String downloadRunTimeoutDescription({required Object minutes}) => 'One download run may transfer for ${minutes} minutes before it pauses and picks up where it left off. Longer runs need fewer pauses on slow connections; a change applies to downloads started after it';

	/// en: '${minutes} minutes'
	String downloadRunTimeoutMinutes({required Object minutes}) => '${minutes} minutes';

	/// en: 'No IPTV connections'
	String get backgroundSyncNoConnections => 'No IPTV connections';

	/// en: 'Sync catalog now'
	String get catalogSyncNow => 'Sync catalog now';

	/// en: 'Download all titles for movies, TV and channels now'
	String get catalogSyncNowDescription => 'Download all titles for movies, TV and channels now';

	/// en: 'Refreshing Trex details'
	String get catalogSyncTitle => 'Refreshing Trex details';

	/// en: 'Live TV'
	String get catalogSyncLive => 'Live TV';

	/// en: 'Movies'
	String get catalogSyncMovies => 'Movies';

	/// en: 'TV / Series'
	String get catalogSyncSeries => 'TV / Series';

	/// en: 'Catalog synced'
	String get catalogSyncDone => 'Catalog synced';

	/// en: 'Catalog sync failed'
	String get catalogSyncFailed => 'Catalog sync failed';

	/// en: 'Waiting for the sync already running…'
	String get catalogSyncWaiting => 'Waiting for the sync already running…';

	/// en: '${received} of ${total}'
	String catalogSyncProgressOf({required Object received, required Object total}) => '${received} of ${total}';

	/// en: '${received} received'
	String catalogSyncProgressUnknown({required Object received}) => '${received} received';

	/// en: 'Catalog mode'
	String get catalogMode => 'Catalog mode';

	/// en: 'Low RAM'
	String get catalogModeLowRam => 'Low RAM';

	/// en: 'Uses less memory and a smaller cache file. Only the categories you have turned on are stored.'
	String get catalogModeLowRamDescription => 'Uses less memory and a smaller cache file. Only the categories you have turned on are stored.';

	/// en: 'Instant search'
	String get catalogModeInstantSearch => 'Instant search';

	/// en: 'Uses more memory and a larger cache file. The whole catalog is stored, so search is instant and un-hiding a category needs no refresh.'
	String get catalogModeInstantSearchDescription => 'Uses more memory and a larger cache file. The whole catalog is stored, so search is instant and un-hiding a category needs no refresh.';

	/// en: 'Mode saved. It will apply the next time a catalog syncs.'
	String get catalogModeNoConnections => 'Mode saved. It will apply the next time a catalog syncs.';

	/// en: 'IPTV cache size'
	String get catalogCacheSize => 'IPTV cache size';

	/// en: 'No catalog downloaded yet'
	String get catalogCacheEmpty => 'No catalog downloaded yet';

	/// en: 'Catalog syncing…'
	String get catalogSyncing => 'Catalog syncing…';

	/// en: '${types} not synced yet — hit Enter to search online'
	String catalogColdHint({required Object types}) => '${types} not synced yet — hit Enter to search online';

	/// en: 'Catalog: ${channels} channels · ${movies} movies · ${series} series · updated ${date}'
	String catalogUpdated({required Object channels, required Object movies, required Object series, required Object date}) => 'Catalog: ${channels} channels · ${movies} movies · ${series} series · updated ${date}';

	/// en: 'Guide & catch-up'
	String get guideAndCatchUp => 'Guide & catch-up';

	/// en: 'Show catch-up badge'
	String get showCatchUpBadge => 'Show catch-up badge';

	/// en: 'Show a badge on channels that offer catch-up TV. Applies when the guide reloads.'
	String get showCatchUpBadgeDescription => 'Show a badge on channels that offer catch-up TV. Applies when the guide reloads.';

	/// en: 'Player'
	String get player => 'Player';

	/// en: 'Player settings'
	String get playerSettings => 'Player settings';

	/// en: 'Decoder, external player and playback options'
	String get playerSettingsDescription => 'Decoder, external player and playback options';

	/// en: 'EPG / TV guide'
	String get epgSection => 'EPG / TV guide';

	/// en: 'Days to load'
	String get epgDaysToLoad => 'Days to load';

	/// en: '(one) {${n} day} (other) {${n} days}'
	String epgDaysCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} day',
		other: '${n} days',
	);

	/// en: 'Update interval'
	String get epgUpdateInterval => 'Update interval';

	/// en: '(one) {Every ${n} hour} (other) {Every ${n} hours}'
	String epgHoursCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Every ${n} hour',
		other: 'Every ${n} hours',
	);

	/// en: 'Manual only'
	String get epgManualOnly => 'Manual only';

	/// en: 'Past days to keep'
	String get epgPastDays => 'Past days to keep';

	/// en: 'None'
	String get epgPastDaysNone => 'None';

	/// en: 'Update on app start'
	String get epgUpdateOnStart => 'Update on app start';

	/// en: 'Refresh the guide when the app starts'
	String get epgUpdateOnStartDescription => 'Refresh the guide when the app starts';

	/// en: 'Time offset'
	String get epgTimeOffset => 'Time offset';

	/// en: 'No offset'
	String get epgNoOffset => 'No offset';

	/// en: '(one) {${n} minute} (other) {${n} minutes}'
	String epgOffsetMinutes({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} minute',
		other: '${n} minutes',
	);

	/// en: 'Update now'
	String get epgUpdateNow => 'Update now';

	/// en: 'Refresh the guide right away'
	String get epgUpdateNowDescription => 'Refresh the guide right away';

	/// en: 'Clear guide'
	String get epgClearGuide => 'Clear guide';

	/// en: 'Delete the downloaded guide data'
	String get epgClearGuideDescription => 'Delete the downloaded guide data';

	/// en: 'Last updated'
	String get epgLastUpdated => 'Last updated';

	/// en: 'Guide contents'
	String get epgGuideCounts => 'Guide contents';

	/// en: 'No guide loaded yet'
	String get epgGuideCountsEmpty => 'No guide loaded yet';

	/// en: 'Never'
	String get epgNeverUpdated => 'Never';

	/// en: 'Last attempt: ${stamp}'
	String epgLastAttemptLine({required Object stamp}) => 'Last attempt: ${stamp}';

	/// en: 'Guide updated'
	String get epgUpdated => 'Guide updated';

	/// en: 'Guide cleared'
	String get epgCleared => 'Guide cleared';

	/// en: 'EPG sources'
	String get epgSourcesTitle => 'EPG sources';

	/// en: 'External guide sources for this connection. The provider guide comes first; added sources fill the gaps.'
	String get epgSourcesDescription => 'External guide sources for this connection. The provider guide comes first; added sources fill the gaps.';

	/// en: 'Two sources is usually enough — every source is downloaded and parsed in full.'
	String get epgSourcesHint => 'Two sources is usually enough — every source is downloaded and parsed in full.';

	/// en: 'Provider guide'
	String get epgProviderSource => 'Provider guide';

	/// en: 'Add source'
	String get epgAddSource => 'Add source';

	/// en: 'Add EPG source'
	String get epgAddSourceTitle => 'Add EPG source';

	/// en: 'XMLTV URL'
	String get epgAddSourceUrlLabel => 'XMLTV URL';

	/// en: 'https://example.com/epg.xml'
	String get epgAddSourceUrlHint => 'https://example.com/epg.xml';

	/// en: 'Name'
	String get epgAddSourceNameLabel => 'Name';

	/// en: 'My EPG'
	String get epgAddSourceNameHint => 'My EPG';

	/// en: 'Delete source'
	String get epgSourceDelete => 'Delete source';

	/// en: 'Delete ${name}? Channels assigned to it go back to automatic matching.'
	String epgSourceDeleteConfirm({required Object name}) => 'Delete ${name}? Channels assigned to it go back to automatic matching.';

	/// en: 'Move up'
	String get epgSourceMoveUp => 'Move up';

	/// en: 'Move down'
	String get epgSourceMoveDown => 'Move down';

	/// en: 'Up to date'
	String get epgSourceStatusUpToDate => 'Up to date';

	/// en: 'Needs refresh'
	String get epgSourceStatusNeedsRefresh => 'Needs refresh';

	/// en: 'Failed'
	String get epgSourceStatusFailed => 'Failed';

	/// en: 'Disabled'
	String get epgSourceStatusDisabled => 'Disabled';

	/// en: 'Never fetched'
	String get epgSourceStatusNeverFetched => 'Never fetched';

	/// en: '${programs} programmes · ${channels} channels'
	String epgSourceStatusDetail({required Object programs, required Object channels}) => '${programs} programmes · ${channels} channels';

	/// en: 'Added sources take precedence'
	String get epgAddedSourcesFirst => 'Added sources take precedence';

	/// en: 'Added sources are tried before the provider guide'
	String get epgAddedSourcesFirstDescription => 'Added sources are tried before the provider guide';

	/// en: 'Time shift'
	String get epgTimeShift => 'Time shift';

	/// en: 'Reload TV details'
	String get epgReloadTvDetails => 'Reload TV details';

	/// en: 'Re-fetch the channel list and the guide, and report what loaded'
	String get epgReloadTvDetailsDescription => 'Re-fetch the channel list and the guide, and report what loaded';

	/// en: '${channels} channels · ${withGuide} matched from the provider feed · ${withoutGuide} without a feed match'
	String epgReloadTvDetailsResult({required Object channels, required Object withGuide, required Object withoutGuide}) => '${channels} channels · ${withGuide} matched from the provider feed · ${withoutGuide} without a feed match';

	/// en: 'The guide is still downloading the latest programmes in the background — the counts above are from the guide you already had, and the new programmes will appear when the download finishes'
	String get epgReloadFeedRefreshingBackground => 'The guide is still downloading the latest programmes in the background — the counts above are from the guide you already had, and the new programmes will appear when the download finishes';

	/// en: 'Downloading the latest programmes…'
	String get epgUpdateNowDownloading => 'Downloading the latest programmes…';

	/// en: 'Downloading the latest programmes… ${detail}'
	String epgUpdateNowDownloadingBytes({required Object detail}) => 'Downloading the latest programmes… ${detail}';

	/// en: 'Download finished — the new programmes will appear when the guide reloads'
	String get epgUpdateNowDownloadFinished => 'Download finished — the new programmes will appear when the guide reloads';

	/// en: 'Match breakdown — manual: ${manual}, tvg-id: ${tvgId}, name: ${name}, loose name: ${loose}, affiliate guess: ${affiliate}, national guess: ${national}, word guess: ${word}'
	String epgReloadMatchBreakdown({required Object manual, required Object tvgId, required Object name, required Object loose, required Object affiliate, required Object national, required Object word}) => 'Match breakdown — manual: ${manual}, tvg-id: ${tvgId}, name: ${name}, loose name: ${loose}, affiliate guess: ${affiliate}, national guess: ${national}, word guess: ${word}';

	/// en: 'No match — ambiguous: ${ambiguous}, foreign: ${foreign}, no tvg-id: ${noTvgId}, tvg-id not in feed: ${tvgIdNotInFeed}, matched but no programmes: ${matchedButNoProgrammes}'
	String epgReloadUnmatchedBreakdown({required Object ambiguous, required Object foreign, required Object noTvgId, required Object tvgIdNotInFeed, required Object matchedButNoProgrammes}) => 'No match — ambiguous: ${ambiguous}, foreign: ${foreign}, no tvg-id: ${noTvgId}, tvg-id not in feed: ${tvgIdNotInFeed}, matched but no programmes: ${matchedButNoProgrammes}';

	/// en: 'Feed sample: ${samples}'
	String epgReloadFeedSample({required Object samples}) => 'Feed sample: ${samples}';

	/// en: 'Unmatched sample: ${samples}'
	String epgReloadUnmatchedSample({required Object samples}) => 'Unmatched sample: ${samples}';

	/// en: '${withId} of ${total} live channels carry a non-empty epg_channel_id'
	String epgReloadEpgChannelIds({required Object withId, required Object total}) => '${withId} of ${total} live channels carry a non-empty epg_channel_id';

	/// en: '${source}: ${channels} feed channels (${withProgrammes} with programmes), ${parsed} programmes before the window filter, ${retained} kept'
	String epgReloadFeedStats({required Object source, required Object channels, required Object withProgrammes, required Object parsed, required Object retained}) => '${source}: ${channels} feed channels (${withProgrammes} with programmes), ${parsed} programmes before the window filter, ${retained} kept';

	/// en: 'Matched but no programmes — feed declares the channel but schedules nothing: ${declared}; programmes exist outside the window: ${outsideWindow}'
	String epgReloadNoProgrammesSplit({required Object declared, required Object outsideWindow}) => 'Matched but no programmes — feed declares the channel but schedules nothing: ${declared}; programmes exist outside the window: ${outsideWindow}';

	/// en: 'All channels (including hidden): ${withGuide} of ${total} matched from the provider feed'
	String epgReloadAllChannels({required Object withGuide, required Object total}) => 'All channels (including hidden): ${withGuide} of ${total} matched from the provider feed';

	/// en: '${source} download: ${detail}'
	String epgReloadFeedDownload({required Object source, required Object detail}) => '${source} download: ${detail}';

	/// en: 'Guide rows already showing programmes before this reload: ${withPrograms} of ${sampled} ${scopeLabel} (short guide: ${shortEpg} · feed: ${feed} · mixed: ${mixed} · no data: ${none} · never fetched: ${notFetched})'
	String epgReloadGuideCoverageSample({required Object withPrograms, required Object sampled, required Object scopeLabel, required Object shortEpg, required Object feed, required Object mixed, required Object none, required Object notFetched}) => 'Guide rows already showing programmes before this reload: ${withPrograms} of ${sampled} ${scopeLabel} (short guide: ${shortEpg} · feed: ${feed} · mixed: ${mixed} · no data: ${none} · never fetched: ${notFetched})';

	/// en: 'sampled rows on screen'
	String get epgReloadGuideCoverageScopeVisible => 'sampled rows on screen';

	/// en: 'matched channels'
	String get epgReloadGuideCoverageScopeMatched => 'matched channels';

	/// en: 'rows in guide order — guide not opened'
	String get epgReloadGuideCoverageScopeGuideOrder => 'rows in guide order — guide not opened';

	/// en: 'Guide not opened at Reload — short-EPG coverage unknown (rows fill in as you open the guide)'
	String get epgReloadGuideCoverageNotOpened => 'Guide not opened at Reload — short-EPG coverage unknown (rows fill in as you open the guide)';

	/// en: 'Playlist check: gained ${gained} guide IDs (${inFeed} of those are in the guide)'
	String epgReloadCheckGained({required Object gained, required Object inFeed}) => 'Playlist check: gained ${gained} guide IDs (${inFeed} of those are in the guide)';

	/// en: 'Playlist check: the playlist adds no guide IDs'
	String get epgReloadCheckNoGain => 'Playlist check: the playlist adds no guide IDs';

	/// en: 'Playlist check failed: ${reason}'
	String epgReloadCheckFailed({required Object reason}) => 'Playlist check failed: ${reason}';

	/// en: 'Guide rows ready: ${count} channels'
	String epgReloadWindowSlideReady({required Object count}) => 'Guide rows ready: ${count} channels';

	/// en: 'Guide rows will fill in as you scroll (slide skipped: ${reason})'
	String epgReloadWindowSlideSkipped({required Object reason}) => 'Guide rows will fill in as you scroll (slide skipped: ${reason})';

	/// en: 'store not built yet'
	String get epgReloadWindowSlideReasonStoreUnavailable => 'store not built yet';

	/// en: 'slide failed'
	String get epgReloadWindowSlideReasonSlideFailed => 'slide failed';

	/// en: 'Download: ${detail}'
	String epgSourceDownloadDetail({required Object detail}) => 'Download: ${detail}';

	/// en: 'Check M3U guide IDs'
	String get epgM3uTvgIdCheck => 'Check M3U guide IDs';

	/// en: 'One-time check: fetch the provider's playlist once and see how many channels without a guide ID gain one from it — and how many of those IDs are in the guide'
	String get epgM3uTvgIdCheckDescription => 'One-time check: fetch the provider\'s playlist once and see how many channels without a guide ID gain one from it — and how many of those IDs are in the guide';

	/// en: '${checked} channels checked · ${noId} without a guide ID · ${gained} gain one from the playlist · ${inFeed} of those are in the guide'
	String epgM3uTvgIdResult({required Object checked, required Object noId, required Object gained, required Object inFeed}) => '${checked} channels checked · ${noId} without a guide ID · ${gained} gain one from the playlist · ${inFeed} of those are in the guide';

	/// en: 'Examples: ${samples}'
	String epgM3uTvgIdSample({required Object samples}) => 'Examples: ${samples}';

	/// en: 'The guide feed was not loaded, so the in-guide count could not be checked — reload the TV details first'
	String get epgM3uTvgIdFeedNotLoaded => 'The guide feed was not loaded, so the in-guide count could not be checked — reload the TV details first';

	/// en: 'The playlist check failed: ${reason}'
	String epgM3uTvgIdFailed({required Object reason}) => 'The playlist check failed: ${reason}';

	/// en: 'Apply these guide IDs'
	String get epgM3uTvgIdApply => 'Apply these guide IDs';

	/// en: 'Applying gives ${gained} channels a guide ID, then reloads the guide so they can match'
	String epgM3uTvgIdApplyNote({required Object gained}) => 'Applying gives ${gained} channels a guide ID, then reloads the guide so they can match';

	/// en: 'Applied ${applied} guide IDs — reloading the guide…'
	String epgM3uTvgIdApplied({required Object applied}) => 'Applied ${applied} guide IDs — reloading the guide…';

	/// en: 'Applied ${applied} guide IDs — ${skipped} kept their hand-assigned guide ID — reloading the guide…'
	String epgM3uTvgIdAppliedSkipped({required Object applied, required Object skipped}) => 'Applied ${applied} guide IDs — ${skipped} kept their hand-assigned guide ID — reloading the guide…';

	/// en: 'The playlist carries no guide IDs the feed doesn't already have'
	String get epgM3uTvgIdNoGain => 'The playlist carries no guide IDs the feed doesn\'t already have';

	/// en: 'the playlist download stalled — ${received} received, ${kept} kept, tap the check again to resume from there'
	String epgM3uTvgIdStalled({required Object received, required Object kept}) => 'the playlist download stalled — ${received} received, ${kept} kept, tap the check again to resume from there';

	/// en: 'the playlist could not be reached — check the connection and try again'
	String get epgM3uTvgIdUnreachable => 'the playlist could not be reached — check the connection and try again';

	/// en: 'the playlist downloaded but reading it timed out — try again'
	String get epgM3uTvgIdParseTimedOut => 'the playlist downloaded but reading it timed out — try again';

	/// en: 'Downloading playlist — ${received} of ${total} (${percent}%)'
	String epgM3uTvgIdProgressWithTotal({required Object received, required Object total, required Object percent}) => 'Downloading playlist — ${received} of ${total} (${percent}%)';

	/// en: 'Downloading playlist — ${received} received'
	String epgM3uTvgIdProgressNoTotal({required Object received}) => 'Downloading playlist — ${received} received';

	/// en: 'Channel list could not be re-fetched — ${reason}'
	String epgReloadChannelListFailed({required Object reason}) => 'Channel list could not be re-fetched — ${reason}';

	/// en: 'Reload failed unexpectedly — ${reason}'
	String epgReloadUnexpectedFailure({required Object reason}) => 'Reload failed unexpectedly — ${reason}';

	/// en: '${source}: loaded — ${matched} of ${channels} channels have guide data'
	String epgFeedOutcomeLoaded({required Object source, required Object matched, required Object channels}) => '${source}: loaded — ${matched} of ${channels} channels have guide data';

	/// en: '${source}: loaded — ${feedChannels} channels in the feed'
	String epgFeedOutcomeLoadedFeedOnly({required Object source, required Object feedChannels}) => '${source}: loaded — ${feedChannels} channels in the feed';

	/// en: '${source}: loaded, but matched none of your ${channels} channels'
	String epgFeedOutcomeLoadedNoMatch({required Object source, required Object channels}) => '${source}: loaded, but matched none of your ${channels} channels';

	/// en: '${source}: loaded, but the feed is empty'
	String epgFeedOutcomeLoadedEmpty({required Object source}) => '${source}: loaded, but the feed is empty';

	/// en: '${source}: loaded, but the feed contains no channels'
	String epgFeedOutcomeLoadedNoChannels({required Object source}) => '${source}: loaded, but the feed contains no channels';

	/// en: '${source}: loaded, but the feed contains no programmes'
	String epgFeedOutcomeLoadedNoPrograms({required Object source}) => '${source}: loaded, but the feed contains no programmes';

	/// en: '${source}: loaded, but all ${parsed} programmes fall outside the loaded window'
	String epgFeedOutcomeLoadedProgramsOutsideWindow({required Object source, required Object parsed}) => '${source}: loaded, but all ${parsed} programmes fall outside the loaded window';

	/// en: '${source}: the panel denied access (HTTP 403)'
	String epgFeedOutcomeDenied({required Object source}) => '${source}: the panel denied access (HTTP 403)';

	/// en: '${source}: the panel is not answering (timed out)'
	String epgFeedOutcomeNotAnswering({required Object source}) => '${source}: the panel is not answering (timed out)';

	/// en: 'the panel denied access (HTTP 403)'
	String get epgFeedDeniedReason => 'the panel denied access (HTTP 403)';

	/// en: 'the panel is not answering (timed out)'
	String get epgFeedNotAnsweringReason => 'the panel is not answering (timed out)';

	/// en: '${source}: waiting — will load when playback stops'
	String epgFeedOutcomeDeferred({required Object source}) => '${source}: waiting — will load when playback stops';

	/// en: '${source}: already fresh — guide loaded recently, no download needed'
	String epgFeedOutcomeSkippedFresh({required Object source}) => '${source}: already fresh — guide loaded recently, no download needed';

	/// en: '${source}: ${reason}'
	String epgFeedOutcomeFailed({required Object source, required Object reason}) => '${source}: ${reason}';

	/// en: 'The panel denied access — the guide couldn't load'
	String get epgGuideDenied => 'The panel denied access — the guide couldn\'t load';

	/// en: 'The panel is not answering — the guide couldn't load'
	String get epgGuideNotAnswering => 'The panel is not answering — the guide couldn\'t load';

	/// en: 'The guide couldn't load'
	String get epgGuideFailed => 'The guide couldn\'t load';

	/// en: 'Guide last updated ${date}'
	String epgGuideStale({required Object date}) => 'Guide last updated ${date}';

	/// en: 'Showing downloaded seasons — the panel refused access on this network'
	String get seasonsFromDownloads => 'Showing downloaded seasons — the panel refused access on this network';

	/// en: 'The panel refused access on this network — see Connection refusals in Settings'
	String get refusedOnThisNetwork => 'The panel refused access on this network — see Connection refusals in Settings';

	/// en: 'Channels without guide'
	String get epgNoGuideTitle => 'Channels without guide';

	/// en: 'Channels with no guide data. Tap Assign to pick a guide for a channel by hand.'
	String get epgNoGuideDescription => 'Channels with no guide data. Tap Assign to pick a guide for a channel by hand.';

	/// en: 'Every channel has guide data'
	String get epgNoGuideEmpty => 'Every channel has guide data';

	/// en: 'Could not load the channels without guide — ${reason}'
	String epgNoGuideLoadFailed({required Object reason}) => 'Could not load the channels without guide — ${reason}';

	/// en: 'No guide source'
	String get epgNoGuideReasonNoSource => 'No guide source';

	/// en: 'No matching guide'
	String get epgNoGuideReasonNoMatch => 'No matching guide';

	/// en: 'No channel ID'
	String get epgNoGuideReasonNoTvgId => 'No channel ID';

	/// en: 'Channel ID not in the guide'
	String get epgNoGuideReasonTvgIdNotInFeed => 'Channel ID not in the guide';

	/// en: 'Guide source failed'
	String get epgNoGuideReasonSourceFailed => 'Guide source failed';

	/// en: 'Guide not loaded yet'
	String get epgNoGuideReasonNotLoaded => 'Guide not loaded yet';

	/// en: 'Name matches more than one guide channel'
	String get epgNoGuideReasonAmbiguous => 'Name matches more than one guide channel';

	/// en: 'Name matches only a guide channel from another country'
	String get epgNoGuideReasonForeign => 'Name matches only a guide channel from another country';

	/// en: 'Matched a guide channel, but it has no programmes in this window'
	String get epgNoGuideReasonMatchedButNoPrograms => 'Matched a guide channel, but it has no programmes in this window';

	/// en: 'Matched a guide channel, but the feed schedules nothing for it'
	String get epgNoGuideReasonMatchedButNoProgramsDeclared => 'Matched a guide channel, but the feed schedules nothing for it';

	/// en: 'Matched a guide channel, but its programmes fall outside this window'
	String get epgNoGuideReasonMatchedButNoProgramsOutsideWindow => 'Matched a guide channel, but its programmes fall outside this window';

	/// en: 'Short EPG'
	String get epgSourceShort => 'Short EPG';

	/// en: 'Feed'
	String get epgSourceFeed => 'Feed';

	/// en: 'Mixed'
	String get epgSourceMixed => 'Mixed';

	/// en: 'Short EPG + feed'
	String get epgSourceMixedDetail => 'Short EPG + feed';

	/// en: 'Candidates: ${candidates}'
	String epgNoGuideCandidates({required Object candidates}) => 'Candidates: ${candidates}';

	/// en: 'Search channels'
	String get epgNoGuideSearchHint => 'Search channels';

	/// en: '${shown} of ${total} channels'
	String epgNoGuideSearchCount({required Object shown, required Object total}) => '${shown} of ${total} channels';

	/// en: 'All reasons'
	String get epgNoGuideReasonAll => 'All reasons';

	/// en: 'Assign EPG'
	String get epgAssignTitle => 'Assign EPG';

	/// en: 'Keep this guide for this channel'
	String get epgKeepLooseMatch => 'Keep this guide for this channel';

	/// en: 'Search guide channels'
	String get epgAssignSearchHint => 'Search guide channels';

	/// en: 'No guide channels match'
	String get epgAssignEmpty => 'No guide channels match';

	/// en: 'Clear assignment'
	String get epgClearAssignment => 'Clear assignment';

	/// en: 'EPG details'
	String get epgDetailsTitle => 'EPG details';

	/// en: 'Guide source'
	String get epgDetailsSource => 'Guide source';

	/// en: 'Guide data from'
	String get epgDetailsGuideSource => 'Guide data from';

	/// en: 'Matched guide channel'
	String get epgDetailsMatchedId => 'Matched guide channel';

	/// en: 'Matched by'
	String get epgDetailsMatchMethod => 'Matched by';

	/// en: 'Programmes'
	String get epgDetailsPrograms => 'Programmes';

	/// en: '(one) {${n} programme} (other) {${n} programmes}'
	String epgDetailsProgramsCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} programme',
		other: '${n} programmes',
	);

	/// en: 'Last fetched'
	String get epgDetailsLastFetch => 'Last fetched';

	/// en: 'Next refresh'
	String get epgDetailsNextFetch => 'Next refresh';

	/// en: 'Why no guide'
	String get epgDetailsWhyNoMatch => 'Why no guide';

	/// en: 'Refresh this channel'
	String get epgDetailsRefresh => 'Refresh this channel';

	/// en: 'Channel ID'
	String get epgMatchMethodTvgId => 'Channel ID';

	/// en: 'Channel name'
	String get epgMatchMethodName => 'Channel name';

	/// en: 'Assigned by hand'
	String get epgMatchMethodManual => 'Assigned by hand';

	/// en: 'Loose name match'
	String get epgMatchMethodNameLoose => 'Loose name match';

	/// en: 'Name (best guess)'
	String get epgMatchMethodNameGuess => 'Name (best guess)';

	/// en: 'Name guess (affiliate)'
	String get epgMatchMethodNameGuessAffiliate => 'Name guess (affiliate)';

	/// en: 'Name guess (national feed)'
	String get epgMatchMethodNameGuessNational => 'Name guess (national feed)';

	/// en: 'Update time'
	String get epgUpdateTime => 'Update time';

	/// en: 'Off'
	String get epgUpdateTimeOff => 'Off';

	/// en: 'Update when the channel list changes'
	String get epgUpdateOnPlaylistChange => 'Update when the channel list changes';

	/// en: 'Refresh the guide when the provider adds or removes channels'
	String get epgUpdateOnPlaylistChangeDescription => 'Refresh the guide when the provider adds or removes channels';

	/// en: 'EPG source added'
	String get epgSourceAdded => 'EPG source added';

	/// en: 'Suggested guides'
	String get epgPresetSectionTitle => 'Suggested guides';

	/// en: 'Added ${name}'
	String epgPresetAdded({required Object name}) => 'Added ${name}';

	/// en: 'EPG source deleted'
	String get epgSourceDeleted => 'EPG source deleted';

	/// en: 'Guide assigned'
	String get epgAssigned => 'Guide assigned';

	/// en: 'Assignment cleared'
	String get epgAssignmentCleared => 'Assignment cleared';

	/// en: 'Xtream Codes'
	String get xtreamSection => 'Xtream Codes';

	/// en: 'Xtream User-Agent'
	String get xtreamUserAgent => 'Xtream User-Agent';

	/// en: 'Player (PlenTV)'
	String get xtreamUserAgentPlayer => 'Player (PlenTV)';

	/// en: 'VLC'
	String get xtreamUserAgentVlc => 'VLC';

	/// en: 'IPTVSmartersPro'
	String get xtreamUserAgentSmarters => 'IPTVSmartersPro';

	/// en: 'Browser (Chrome)'
	String get xtreamUserAgentBrowser => 'Browser (Chrome)';

	/// en: 'Custom'
	String get xtreamUserAgentCustom => 'Custom';

	/// en: 'Custom User-Agent'
	String get xtreamUserAgentCustomTitle => 'Custom User-Agent';

	/// en: 'Tap to enter a User-Agent'
	String get xtreamUserAgentCustomHint => 'Tap to enter a User-Agent';

	/// en: 'Enter a User-Agent first'
	String get xtreamUserAgentCustomEmpty => 'Enter a User-Agent first';

	/// en: 'Series catalog'
	String get catalogDiagnosticsTitle => 'Series catalog';

	/// en: 'What this phone loaded from the series catalog — send a screenshot if TV search still finds nothing.'
	String get catalogDiagnosticsHint => 'What this phone loaded from the series catalog — send a screenshot if TV search still finds nothing.';

	/// en: 'Loading catalog…'
	String get catalogDiagnosticsLoading => 'Loading catalog…';

	/// en: 'Could not load the catalog details.'
	String get catalogDiagnosticsFailed => 'Could not load the catalog details.';

	/// en: 'Series loaded (all categories): ${count}'
	String catalogDiagnosticsUnfilteredRows({required Object count}) => 'Series loaded (all categories): ${count}';

	/// en: 'Series categories: ${count}'
	String catalogDiagnosticsCategoryCount({required Object count}) => 'Series categories: ${count}';

	/// en: 'In ${category}: ${count}'
	String catalogDiagnosticsPerCategory({required Object category, required Object count}) => 'In ${category}: ${count}';

	/// en: 'Category initials turned off: ${count}'
	String catalogDiagnosticsDisabledInitials({required Object count}) => 'Category initials turned off: ${count}';

	/// en: 'Categories turned off: ${count}'
	String catalogDiagnosticsDisabledCategories({required Object count}) => 'Categories turned off: ${count}';

	/// en: 'Guide coverage'
	String get guideCoverageTitle => 'Guide coverage';

	/// en: 'No guide data loaded yet — open Live TV and the guide fills this in.'
	String get guideCoverageNone => 'No guide data loaded yet — open Live TV and the guide fills this in.';

	/// en: '${percent}% of guide channels have programmes (${withPrograms} of ${total})'
	String guideCoverageLine({required Object percent, required Object withPrograms, required Object total}) => '${percent}% of guide channels have programmes (${withPrograms} of ${total})';

	/// en: 'From feed by channel id: ${byId} · by name: ${byName} · short guide: ${shortEpg} · no data: ${none}'
	String guideCoverageSplit({required Object byId, required Object byName, required Object shortEpg, required Object none}) => 'From feed by channel id: ${byId} · by name: ${byName} · short guide: ${shortEpg} · no data: ${none}';

	/// en: '${count} from an older cache (source unknown)'
	String guideCoverageUnknown({required Object count}) => '${count} from an older cache (source unknown)';

	/// en: 'Feed lists ${count} channel ids'
	String guideCoverageFeedIds({required Object count}) => 'Feed lists ${count} channel ids';

	/// en: 'Last search'
	String get lastSearchTitle => 'Last search';

	/// en: 'No search yet — search for something, then check back here.'
	String get lastSearchNone => 'No search yet — search for something, then check back here.';

	/// en: '“${query}” · ${totalMs} ms${scoped}'
	String lastSearchQuery({required Object query, required Object totalMs, required Object scoped}) => '“${query}” · ${totalMs} ms${scoped}';

	/// en: ' · scoped'
	String get lastSearchScopedSuffix => ' · scoped';

	/// en: '${section}: ${returned} found · load ${loadRows} rows in ${loadMs} ms (${source}) · sweep ${sweep} · partial ${partial} · hidden ${hidden} · ${ms} ms'
	String lastSearchSection({required Object section, required Object returned, required Object loadRows, required Object loadMs, required Object source, required Object sweep, required Object partial, required Object hidden, required Object ms}) => '${section}: ${returned} found · load ${loadRows} rows in ${loadMs} ms (${source}) · sweep ${sweep} · partial ${partial} · hidden ${hidden} · ${ms} ms';

	/// en: '${name} hidden'
	String channelHidden({required Object name}) => '${name} hidden';

	/// en: 'Hidden channels'
	String get hiddenChannelsTitle => 'Hidden channels';

	/// en: 'No hidden channels on this connection. Long-press a channel in the guide to hide it.'
	String get hiddenChannelsNone => 'No hidden channels on this connection. Long-press a channel in the guide to hide it.';

	/// en: '${count} hidden'
	String hiddenChannelsCount({required Object count}) => '${count} hidden';

	/// en: 'Unhide all'
	String get unhideAll => 'Unhide all';

	/// en: '${section}: ${returned} found · load never landed · sweep ${sweep} · partial ${partial} · hidden ${hidden} · ${ms} ms'
	String lastSearchSectionLoadNeverLanded({required Object section, required Object returned, required Object sweep, required Object partial, required Object hidden, required Object ms}) => '${section}: ${returned} found · load never landed · sweep ${sweep} · partial ${partial} · hidden ${hidden} · ${ms} ms';

	/// en: '${section}: skipped'
	String lastSearchSectionSkipped({required Object section}) => '${section}: skipped';

	/// en: 'Mini-player'
	String get miniPlayerTitle => 'Mini-player';

	/// en: 'No tune yet — play a channel in Live TV, then check back here.'
	String get miniPlayerNone => 'No tune yet — play a channel in Live TV, then check back here.';

	/// en: '${channel} · ${backend}'
	String miniPlayerChannel({required Object channel, required Object backend}) => '${channel} · ${backend}';

	/// en: 'First frame: restart event · ${ms} ms'
	String miniPlayerRevealEvent({required Object ms}) => 'First frame: restart event · ${ms} ms';

	/// en: 'First frame: already rendered · ${ms} ms'
	String miniPlayerRevealLatch({required Object ms}) => 'First frame: already rendered · ${ms} ms';

	/// en: 'First frame: watchdog reveal after ${ms} ms — no frame was reported'
	String miniPlayerRevealWatchdog({required Object ms}) => 'First frame: watchdog reveal after ${ms} ms — no frame was reported';

	/// en: 'First frame: not revealed yet'
	String get miniPlayerRevealNone => 'First frame: not revealed yet';

	/// en: 'Restart seen: yes'
	String get miniPlayerRestartYes => 'Restart seen: yes';

	/// en: 'Restart seen: no'
	String get miniPlayerRestartNo => 'Restart seen: no';

	/// en: 'Video rect sent: yes'
	String get miniPlayerRectYes => 'Video rect sent: yes';

	/// en: 'Video rect sent: no'
	String get miniPlayerRectNo => 'Video rect sent: no';

	/// en: 'Rect: ${rect}'
	String miniPlayerRectValues({required Object rect}) => 'Rect: ${rect}';

	/// en: 'Could not start: ${reason}'
	String miniPlayerFailReason({required Object reason}) => 'Could not start: ${reason}';

	/// en: 'No recording available for ${programme} on ${channel}'
	String miniPlayerMissingRecording({required Object programme, required Object channel}) => 'No recording available for ${programme} on ${channel}';

	/// en: 'No recording available for this programme on ${channel}'
	String miniPlayerMissingRecordingNoProgramme({required Object channel}) => 'No recording available for this programme on ${channel}';

	/// en: 'Line busy — another stream is using your connection'
	String get miniPlayerLineBusy => 'Line busy — another stream is using your connection';

	/// en: 'Watch live'
	String get miniPlayerWatchLive => 'Watch live';

	/// en: '${count} groups off'
	String groupsOff({required Object count}) => '${count} groups off';

	/// en: 'Connection refusals'
	String get refusalsTitle => 'Connection refusals';

	/// en: 'Every time the provider refuses a request — what it answered and when. No usernames or passwords are stored here.'
	String get refusalsDescription => 'Every time the provider refuses a request — what it answered and when. No usernames or passwords are stored here.';

	/// en: 'No refusals recorded yet.'
	String get refusalsEmpty => 'No refusals recorded yet.';

	/// en: '(one) {1 refusal recorded} (other) {${n} refusals recorded}'
	String refusalsCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '1 refusal recorded',
		other: '${n} refusals recorded',
	);

	/// en: 'Copy refusals'
	String get refusalsCopy => 'Copy refusals';

	/// en: 'Refusals copied to clipboard'
	String get refusalsCopied => 'Refusals copied to clipboard';

	/// en: 'Clear refusals'
	String get refusalsClear => 'Clear refusals';

	/// en: 'Refusals cleared'
	String get refusalsCleared => 'Refusals cleared';

	/// en: 'Test the connection now'
	String get refusalsTest => 'Test the connection now';

	/// en: 'Panel answered — the block has lifted'
	String get refusalsTestOk => 'Panel answered — the block has lifted';

	/// en: 'Still refused (HTTP 403) — see the newest entry'
	String get refusalsTestRefused => 'Still refused (HTTP 403) — see the newest entry';

	/// en: 'Test failed'
	String get refusalsTestFailed => 'Test failed';

	/// en: 'Status'
	String get refusalsStatus => 'Status';

	/// en: 'Time'
	String get refusalsTime => 'Time';

	/// en: 'Connection'
	String get refusalsConnection => 'Connection';

	/// en: 'Network'
	String get refusalsNetwork => 'Network';

	/// en: 'User-Agent'
	String get refusalsUserAgent => 'User-Agent';

	/// en: 'Response headers'
	String get refusalsHeaders => 'Response headers';

	/// en: 'Response body'
	String get refusalsBody => 'Response body';

	/// en: 'Decoder: ${decoder}'
	String miniPlayerDecoder({required Object decoder}) => 'Decoder: ${decoder}';

	/// en: 'Video output: ${vo}'
	String miniPlayerVo({required Object vo}) => 'Video output: ${vo}';

	/// en: 'Rect wait: ${outcome}'
	String miniPlayerRectOutcome({required Object outcome}) => 'Rect wait: ${outcome}';

	/// en: 'First video packet: ${ms} ms'
	String miniPlayerTimeToVideo({required Object ms}) => 'First video packet: ${ms} ms';

	/// en: 'Memo forced software decode'
	String get miniPlayerMemoForced => 'Memo forced software decode';

	/// en: 'Surface ready at open: ${ready}'
	String miniPlayerSurfaceReady({required Object ready}) => 'Surface ready at open: ${ready}';
}

// Path: iptvCategories
class Translations$iptvCategories$en {
	Translations$iptvCategories$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '${name} categories'
	String title({required Object name}) => '${name} categories';

	/// en: 'Turn off a category to hide its channels and on-demand titles. Changes apply right away.'
	String get intro => 'Turn off a category to hide its channels and on-demand titles. Changes apply right away.';

	/// en: '${count} categories hidden'
	String hiddenTotal({required Object count}) => '${count} categories hidden';

	/// en: 'Live TV categories'
	String get liveTvHeading => 'Live TV categories';

	/// en: 'Movies categories'
	String get moviesHeading => 'Movies categories';

	/// en: 'TV Series categories'
	String get seriesHeading => 'TV Series categories';

	/// en: 'Groups'
	String get groupsHeading => 'Groups';

	/// en: '${total} categories, ${hidden} hidden'
	String sectionCount({required Object total, required Object hidden}) => '${total} categories, ${hidden} hidden';

	/// en: '${total} groups, ${hidden} hidden'
	String groupsSectionCount({required Object total, required Object hidden}) => '${total} groups, ${hidden} hidden';

	/// en: 'Turn off whole groups at once'
	String get initialsHeading => 'Turn off whole groups at once';

	/// en: 'These letters start a lot of category names — turning one off hides every category that starts with it, in Live TV, Movies and TV Series.'
	String get initialsSubheading => 'These letters start a lot of category names — turning one off hides every category that starts with it, in Live TV, Movies and TV Series.';

	/// en: 'These letters start a lot of group names — turning one off hides every group that starts with it.'
	String get initialsSubheadingM3u => 'These letters start a lot of group names — turning one off hides every group that starts with it.';

	/// en: '${initial} — ${count} categories (all types)'
	String initialRow({required Object initial, required Object count}) => '${initial} — ${count} categories (all types)';

	/// en: '${initial} — ${count} groups'
	String initialRowM3u({required Object initial, required Object count}) => '${initial} — ${count} groups';

	/// en: 'Show all'
	String get showAll => 'Show all';

	/// en: 'Hide all'
	String get hideAll => 'Hide all';

	/// en: 'Could not load the categories. Check the connection and try again.'
	String get loadFailed => 'Could not load the categories. Check the connection and try again.';

	/// en: 'Could not load this section.'
	String get sectionLoadFailed => 'Could not load this section.';

	/// en: 'Retry'
	String get retry => 'Retry';

	/// en: 'Could not save that change. Try again.'
	String get persistFailed => 'Could not save that change. Try again.';

	/// en: 'Those categories were cleared to save space. Refresh the catalog to bring their shows back.'
	String get unhiddenNeedsRefresh => 'Those categories were cleared to save space. Refresh the catalog to bring their shows back.';

	/// en: 'Refresh'
	String get unhiddenRefresh => 'Refresh';

	/// en: 'Catalog refreshed — the shows are back.'
	String get unhiddenRefreshDone => 'Catalog refreshed — the shows are back.';

	/// en: 'That refresh didn't finish. Try again.'
	String get unhiddenRefreshFailed => 'That refresh didn\'t finish. Try again.';
}

// Path: appIcon.names
class Translations$appIcon$names$en {
	Translations$appIcon$names$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Midnight'
	String get midnight => 'Midnight';

	/// en: 'Ember'
	String get ember => 'Ember';

	/// en: 'Paper'
	String get paper => 'Paper';

	/// en: 'OLED'
	String get oled => 'OLED';

	/// en: 'Line'
	String get line => 'Line';

	/// en: 'Ocean'
	String get ocean => 'Ocean';

	/// en: 'Ultraviolet'
	String get ultraviolet => 'Ultraviolet';

	/// en: 'Matcha'
	String get matcha => 'Matcha';

	/// en: 'Sunset'
	String get sunset => 'Sunset';

	/// en: 'Gold'
	String get gold => 'Gold';

	/// en: 'Titanium'
	String get titanium => 'Titanium';

	/// en: 'Glass'
	String get glass => 'Glass';

	/// en: 'CRT'
	String get crt => 'CRT';

	/// en: 'VHS'
	String get vhs => 'VHS';

	/// en: 'Synthwave'
	String get synthwave => 'Synthwave';

	/// en: 'Pixel'
	String get pixel => 'Pixel';

	/// en: 'Neon'
	String get neon => 'Neon';

	/// en: 'Sticker'
	String get sticker => 'Sticker';

	/// en: 'Ticket'
	String get ticket => 'Ticket';

	/// en: 'Pop'
	String get pop => 'Pop';

	/// en: 'Strata'
	String get strata => 'Strata';

	/// en: 'Facet'
	String get facet => 'Facet';

	/// en: 'Tilde'
	String get tilde => 'Tilde';
}

// Path: common.ratingSource
class Translations$common$ratingSource$en {
	Translations$common$ratingSource$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Critics'
	String get critic => 'Critics';

	/// en: 'Audience'
	String get audience => 'Audience';

	/// en: 'IMDb'
	String get imdb => 'IMDb';

	/// en: 'TMDB'
	String get tmdb => 'TMDB';

	/// en: 'Rotten Tomatoes'
	String get rottenTomatoes => 'Rotten Tomatoes';

	/// en: 'Rotten Tomatoes critics'
	String get rottenTomatoesCritic => 'Rotten Tomatoes critics';

	/// en: 'Rotten Tomatoes audience'
	String get rottenTomatoesAudience => 'Rotten Tomatoes audience';

	/// en: 'Metacritic'
	String get metacritic => 'Metacritic';

	/// en: 'Letterboxd'
	String get letterboxd => 'Letterboxd';
}

// Path: common.mediaKind
class Translations$common$mediaKind$en {
	Translations$common$mediaKind$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Movie'
	String get movie => 'Movie';

	/// en: 'Show'
	String get show => 'Show';

	/// en: 'Season'
	String get season => 'Season';

	/// en: 'Episode'
	String get episode => 'Episode';

	/// en: 'Artist'
	String get artist => 'Artist';

	/// en: 'Album'
	String get album => 'Album';

	/// en: 'Track'
	String get track => 'Track';

	/// en: 'Collection'
	String get collection => 'Collection';

	/// en: 'Playlist'
	String get playlist => 'Playlist';

	/// en: 'Clip'
	String get clip => 'Clip';

	/// en: 'Photo'
	String get photo => 'Photo';

	/// en: 'Folder'
	String get folder => 'Folder';
}

// Path: supporter.errors
class Translations$supporter$errors$en {
	Translations$supporter$errors$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Purchases aren't available. Check that you're signed in to the store and purchases are allowed on this device.'
	String get storeUnavailable => 'Purchases aren\'t available. Check that you\'re signed in to the store and purchases are allowed on this device.';

	/// en: 'The Supporter purchase isn't available in your store right now.'
	String get productNotFound => 'The Supporter purchase isn\'t available in your store right now.';

	/// en: 'Couldn't load the price. Check your connection and try again.'
	String get productQueryFailed => 'Couldn\'t load the price. Check your connection and try again.';

	/// en: 'The purchase didn't go through. Try again.'
	String get purchaseFailed => 'The purchase didn\'t go through. Try again.';

	/// en: 'Couldn't reach the store to restore your purchase. Try again.'
	String get restoreFailed => 'Couldn\'t reach the store to restore your purchase. Try again.';

	/// en: 'No Supporter purchase was found for this store account.'
	String get nothingToRestore => 'No Supporter purchase was found for this store account.';
}

// Path: themeEditor.slots
class Translations$themeEditor$slots$en {
	Translations$themeEditor$slots$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Background'
	String get bg => 'Background';

	/// en: 'Surface'
	String get surface => 'Surface';

	/// en: 'Outline'
	String get outline => 'Outline';

	/// en: 'Text'
	String get text => 'Text';

	/// en: 'Secondary text'
	String get textMuted => 'Secondary text';

	/// en: 'Accent'
	String get accent => 'Accent';
}

// Path: themeEditor.contrast
class Translations$themeEditor$contrast$en {
	Translations$themeEditor$contrast$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Text on background'
	String get textOnBg => 'Text on background';

	/// en: 'Text on surface'
	String get textOnSurface => 'Text on surface';

	/// en: 'Secondary text on background'
	String get textMutedOnBg => 'Secondary text on background';

	/// en: 'Secondary text on surface'
	String get textMutedOnSurface => 'Secondary text on surface';

	/// en: 'Accent on background'
	String get accentOnBg => 'Accent on background';

	/// en: 'Accent on surface'
	String get accentOnSurface => 'Accent on surface';

	/// en: 'Button label on accent'
	String get labelOnAccent => 'Button label on accent';
}

// Path: hotkeys.actions
class Translations$hotkeys$actions$en {
	Translations$hotkeys$actions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Play/Pause'
	String get playPause => 'Play/Pause';

	/// en: 'Volume Up'
	String get volumeUp => 'Volume Up';

	/// en: 'Volume Down'
	String get volumeDown => 'Volume Down';

	/// en: 'Seek Forward (${seconds}s)'
	String seekForward({required Object seconds}) => 'Seek Forward (${seconds}s)';

	/// en: 'Seek Backward (${seconds}s)'
	String seekBackward({required Object seconds}) => 'Seek Backward (${seconds}s)';

	/// en: 'Toggle Fullscreen'
	String get fullscreenToggle => 'Toggle Fullscreen';

	/// en: 'Toggle Mute'
	String get muteToggle => 'Toggle Mute';

	/// en: 'Toggle Subtitles'
	String get subtitleToggle => 'Toggle Subtitles';

	/// en: 'Next Audio Track'
	String get audioTrackNext => 'Next Audio Track';

	/// en: 'Next Subtitle Track'
	String get subtitleTrackNext => 'Next Subtitle Track';

	/// en: 'Next Chapter'
	String get chapterNext => 'Next Chapter';

	/// en: 'Previous Chapter'
	String get chapterPrevious => 'Previous Chapter';

	/// en: 'Next Episode'
	String get episodeNext => 'Next Episode';

	/// en: 'Previous Episode'
	String get episodePrevious => 'Previous Episode';

	/// en: 'Increase Speed'
	String get speedIncrease => 'Increase Speed';

	/// en: 'Decrease Speed'
	String get speedDecrease => 'Decrease Speed';

	/// en: 'Reset Speed'
	String get speedReset => 'Reset Speed';

	/// en: 'Zoom In'
	String get zoomIn => 'Zoom In';

	/// en: 'Zoom Out'
	String get zoomOut => 'Zoom Out';

	/// en: 'Reset Zoom'
	String get zoomReset => 'Reset Zoom';

	/// en: 'Seek to Next Subtitle'
	String get subSeekNext => 'Seek to Next Subtitle';

	/// en: 'Seek to Previous Subtitle'
	String get subSeekPrev => 'Seek to Previous Subtitle';

	/// en: 'Toggle Shaders'
	String get shaderToggle => 'Toggle Shaders';

	/// en: 'Skip Intro/Credits'
	String get skipMarker => 'Skip Intro/Credits';

	/// en: 'Take Screenshot'
	String get screenshot => 'Take Screenshot';
}

// Path: videoControls.pipErrors
class Translations$videoControls$pipErrors$en {
	Translations$videoControls$pipErrors$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Requires Android 8.0 or newer'
	String get androidVersion => 'Requires Android 8.0 or newer';

	/// en: 'Requires iOS 15.0 or newer'
	String get iosVersion => 'Requires iOS 15.0 or newer';

	/// en: 'Picture-in-picture is disabled. Enable it in system settings.'
	String get permissionDisabled => 'Picture-in-picture is disabled. Enable it in system settings.';

	/// en: 'Device doesn't support picture-in-picture mode'
	String get notSupported => 'Device doesn\'t support picture-in-picture mode';

	/// en: 'Failed to switch video output for picture-in-picture'
	String get voSwitchFailed => 'Failed to switch video output for picture-in-picture';

	/// en: 'Picture-in-picture failed to start'
	String get failed => 'Picture-in-picture failed to start';

	/// en: 'Picture-in-picture could not be prepared'
	String get prepareFailed => 'Picture-in-picture could not be prepared';

	/// en: 'An error occurred: ${error}'
	String unknown({required Object error}) => 'An error occurred: ${error}';
}

// Path: accountPreferences.groups
class Translations$accountPreferences$groups$en {
	Translations$accountPreferences$groups$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Audio & subtitles'
	String get audioAndSubtitles => 'Audio & subtitles';

	/// en: 'Library'
	String get libraryDisplay => 'Library';

	/// en: 'Personal media'
	String get personalMedia => 'Personal media';
}

// Path: accountPreferences.subtitleModes
class Translations$accountPreferences$subtitleModes$en {
	Translations$accountPreferences$subtitleModes$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Manually selected'
	String get none => 'Manually selected';

	/// en: 'Never turn subtitles on by itself.'
	String get noneDescription => 'Never turn subtitles on by itself.';

	/// en: 'Follow the track flags'
	String get defaultMode => 'Follow the track flags';

	/// en: 'Use the default and forced flags stored on each subtitle track.'
	String get defaultModeDescription => 'Use the default and forced flags stored on each subtitle track.';

	/// en: 'Always enabled'
	String get always => 'Always enabled';

	/// en: 'Turn on a subtitle track in the preferred language whenever one exists.'
	String get alwaysDescription => 'Turn on a subtitle track in the preferred language whenever one exists.';

	/// en: 'Only forced subtitles'
	String get onlyForced => 'Only forced subtitles';

	/// en: 'Load only the tracks marked as forced.'
	String get onlyForcedDescription => 'Load only the tracks marked as forced.';

	/// en: 'Shown with foreign audio'
	String get smart => 'Shown with foreign audio';

	/// en: 'Turn subtitles on only when the audio is in another language.'
	String get smartDescription => 'Turn subtitles on only when the audio is in another language.';
}

// Path: accountPreferences.subtitleAccessibilityOptions
class Translations$accountPreferences$subtitleAccessibilityOptions$en {
	Translations$accountPreferences$subtitleAccessibilityOptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Prefer non-SDH subtitles'
	String get preferNonSdh => 'Prefer non-SDH subtitles';

	/// en: 'Prefer SDH subtitles'
	String get preferSdh => 'Prefer SDH subtitles';

	/// en: 'Only SDH subtitles'
	String get onlySdh => 'Only SDH subtitles';

	/// en: 'Only non-SDH subtitles'
	String get onlyNonSdh => 'Only non-SDH subtitles';
}

// Path: accountPreferences.forcedSubtitleOptions
class Translations$accountPreferences$forcedSubtitleOptions$en {
	Translations$accountPreferences$forcedSubtitleOptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Prefer non-forced subtitles'
	String get preferNonForced => 'Prefer non-forced subtitles';

	/// en: 'Prefer forced subtitles'
	String get preferForced => 'Prefer forced subtitles';

	/// en: 'Only forced subtitles'
	String get onlyForced => 'Only forced subtitles';

	/// en: 'Only non-forced subtitles'
	String get onlyNonForced => 'Only non-forced subtitles';
}

// Path: accountPreferences.watchedIndicatorOptions
class Translations$accountPreferences$watchedIndicatorOptions$en {
	Translations$accountPreferences$watchedIndicatorOptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Never'
	String get none => 'Never';

	/// en: 'Movies and TV shows'
	String get moviesAndShows => 'Movies and TV shows';

	/// en: 'Movies only'
	String get movies => 'Movies only';

	/// en: 'TV shows only'
	String get shows => 'TV shows only';
}

// Path: accountPreferences.mediaReviewsOptions
class Translations$accountPreferences$mediaReviewsOptions$en {
	Translations$accountPreferences$mediaReviewsOptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Users and critics'
	String get usersAndCritics => 'Users and critics';

	/// en: 'Users only'
	String get usersOnly => 'Users only';

	/// en: 'Critics only'
	String get criticsOnly => 'Critics only';

	/// en: 'Hidden'
	String get nobody => 'Hidden';
}

// Path: discover.person
class Translations$discover$person$en {
	Translations$discover$person$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Born'
	String get born => 'Born';

	/// en: 'Died'
	String get died => 'Died';

	/// en: 'Birthplace'
	String get birthplace => 'Birthplace';

	/// en: '${date} (age ${age})'
	String dateWithAge({required Object date, required Object age}) => '${date} (age ${age})';

	/// en: '${date} (aged ${age})'
	String dateWithAgeAtDeath({required Object date, required Object age}) => '${date} (aged ${age})';
}

// Path: libraries.tabs
class Translations$libraries$tabs$en {
	Translations$libraries$tabs$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Recommended'
	String get recommended => 'Recommended';

	/// en: 'Browse'
	String get browse => 'Browse';

	/// en: 'Collections'
	String get collections => 'Collections';

	/// en: 'Playlists'
	String get playlists => 'Playlists';

	/// en: 'Categories'
	String get categories => 'Categories';

	/// en: 'Favourites'
	String get favorites => 'Favourites';

	/// en: 'Genres'
	String get genres => 'Genres';
}

// Path: libraries.groupings
class Translations$libraries$groupings$en {
	Translations$libraries$groupings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Grouping'
	String get title => 'Grouping';

	/// en: 'All'
	String get all => 'All';

	/// en: 'Movies'
	String get movies => 'Movies';

	/// en: 'TV Shows'
	String get shows => 'TV Shows';

	/// en: 'Seasons'
	String get seasons => 'Seasons';

	/// en: 'Episodes'
	String get episodes => 'Episodes';

	/// en: 'Artists'
	String get artists => 'Artists';

	/// en: 'Albums'
	String get albums => 'Albums';

	/// en: 'Tracks'
	String get tracks => 'Tracks';

	/// en: 'Folders'
	String get folders => 'Folders';
}

// Path: libraries.filterCategories
class Translations$libraries$filterCategories$en {
	Translations$libraries$filterCategories$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Genre'
	String get genre => 'Genre';

	/// en: 'Year'
	String get year => 'Year';

	/// en: 'Content Rating'
	String get contentRating => 'Content Rating';

	/// en: 'Tag'
	String get tag => 'Tag';

	/// en: 'Unwatched'
	String get unwatched => 'Unwatched';

	/// en: 'Unplayed'
	String get unplayed => 'Unplayed';

	/// en: 'Favorites'
	String get favorites => 'Favorites';

	/// en: 'File Path'
	String get filePath => 'File Path';
}

// Path: libraries.sortLabels
class Translations$libraries$sortLabels$en {
	Translations$libraries$sortLabels$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Title'
	String get title => 'Title';

	/// en: 'Date Added'
	String get dateAdded => 'Date Added';

	/// en: 'Release Date'
	String get releaseDate => 'Release Date';

	/// en: 'Rating'
	String get rating => 'Rating';

	/// en: 'Community Rating'
	String get communityRating => 'Community Rating';

	/// en: 'Critic Rating'
	String get criticRating => 'Critic Rating';

	/// en: 'User Rating'
	String get userRating => 'User Rating';

	/// en: 'Date Played'
	String get datePlayed => 'Date Played';

	/// en: 'Play Count'
	String get playCount => 'Play Count';

	/// en: 'Production Year'
	String get productionYear => 'Production Year';

	/// en: 'Runtime'
	String get runtime => 'Runtime';

	/// en: 'Official Rating'
	String get officialRating => 'Official Rating';

	/// en: 'Premiere Date'
	String get premiereDate => 'Premiere Date';

	/// en: 'Start Date'
	String get startDate => 'Start Date';

	/// en: 'Air Time'
	String get airTime => 'Air Time';

	/// en: 'Studio'
	String get studio => 'Studio';

	/// en: 'Random'
	String get random => 'Random';

	/// en: 'Date Shared'
	String get dateShared => 'Date Shared';

	/// en: 'Latest Episode Air Date'
	String get latestEpisodeAirDate => 'Latest Episode Air Date';

	/// en: 'Last Episode Date Added'
	String get lastEpisodeDateAdded => 'Last Episode Date Added';

	/// en: 'Date Downloaded'
	String get dateDownloaded => 'Date Downloaded';

	/// en: 'Size'
	String get size => 'Size';

	/// en: 'Library'
	String get library => 'Library';
}

// Path: libraries.advancedFilters
class Translations$libraries$advancedFilters$en {
	Translations$libraries$advancedFilters$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Include'
	String get include => 'Include';

	/// en: 'Exclude'
	String get exclude => 'Exclude';

	/// en: 'Any'
	String get any => 'Any';

	/// en: 'Yes'
	String get yes => 'Yes';

	/// en: 'No'
	String get no => 'No';

	/// en: 'Not ${value}'
	String not({required Object value}) => 'Not ${value}';

	/// en: '${count} selected'
	String valueCount({required Object count}) => '${count} selected';

	/// en: '${count} excluded'
	String valueCountExcluded({required Object count}) => '${count} excluded';

	/// en: 'Search values'
	String get searchValues => 'Search values';

	/// en: 'No values'
	String get noValues => 'No values';

	/// en: 'Contains'
	String get matchContains => 'Contains';

	/// en: 'Does not contain'
	String get matchNotContains => 'Does not contain';

	/// en: 'Is'
	String get matchIs => 'Is';

	/// en: 'Is not'
	String get matchIsNot => 'Is not';

	/// en: 'Begins with'
	String get matchBeginsWith => 'Begins with';

	/// en: 'Ends with'
	String get matchEndsWith => 'Ends with';

	/// en: 'Type to match'
	String get textHint => 'Type to match';

	/// en: 'From'
	String get from => 'From';

	/// en: 'To'
	String get to => 'To';

	/// en: '${from} to ${to}'
	String range({required Object from, required Object to}) => '${from} to ${to}';

	/// en: '${value} and up'
	String atLeast({required Object value}) => '${value} and up';

	/// en: 'Up to ${value}'
	String atMost({required Object value}) => 'Up to ${value}';

	/// en: 'Last ${count} days'
	String dateLastDays({required Object count}) => 'Last ${count} days';

	/// en: 'Past year'
	String get dateLastYear => 'Past year';

	/// en: 'Older than ${count} days'
	String dateOlderThanDays({required Object count}) => 'Older than ${count} days';

	/// en: 'Older than a year'
	String get dateOlderThanYear => 'Older than a year';
}

// Path: explore.rows
class Translations$explore$rows$en {
	Translations$explore$rows$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Watchlist'
	String get watchlist => 'Watchlist';

	/// en: 'Recommended Movies'
	String get recommendedMovies => 'Recommended Movies';

	/// en: 'Recommended Shows'
	String get recommendedShows => 'Recommended Shows';

	/// en: 'Trending Movies'
	String get trendingMovies => 'Trending Movies';

	/// en: 'Trending Shows'
	String get trendingShows => 'Trending Shows';

	/// en: 'Popular Movies'
	String get popularMovies => 'Popular Movies';

	/// en: 'Popular Shows'
	String get popularShows => 'Popular Shows';

	/// en: 'Trending Anime'
	String get trendingAnime => 'Trending Anime';

	/// en: 'Suggested Anime'
	String get suggestedAnime => 'Suggested Anime';

	/// en: 'Top Airing Anime'
	String get airingAnime => 'Top Airing Anime';

	/// en: 'Most Popular Anime'
	String get popularAnime => 'Most Popular Anime';

	/// en: 'Trending'
	String get trending => 'Trending';

	/// en: 'Upcoming Movies'
	String get upcomingMovies => 'Upcoming Movies';

	/// en: 'Upcoming Shows'
	String get upcomingShows => 'Upcoming Shows';
}

// Path: explore.status
class Translations$explore$status$en {
	Translations$explore$status$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Airing'
	String get airing => 'Airing';

	/// en: 'Ended'
	String get ended => 'Ended';

	/// en: 'Canceled'
	String get canceled => 'Canceled';

	/// en: 'Upcoming'
	String get upcoming => 'Upcoming';
}

// Path: explore.badge
class Translations$explore$badge$en {
	Translations$explore$badge$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '#${n} popular'
	String rankPopular({required Object n}) => '#${n} popular';

	/// en: '#${n} airing'
	String rankAiring({required Object n}) => '#${n} airing';

	/// en: '#${n} rated'
	String rankRated({required Object n}) => '#${n} rated';

	/// en: '#${n} trending'
	String rankTrending({required Object n}) => '#${n} trending';

	/// en: '#${n} in ${season}'
	String rankSeasonal({required Object n, required Object season}) => '#${n} in ${season}';

	/// en: '${n} watching'
	String watchingNow({required Object n}) => '${n} watching';

	/// en: 'Available'
	String get available => 'Available';

	/// en: 'Partly available'
	String get partiallyAvailable => 'Partly available';

	/// en: '4K available'
	String get availableIn4k => '4K available';

	/// en: 'Requested'
	String get requested => 'Requested';

	/// en: 'Pending approval'
	String get pendingApproval => 'Pending approval';

	/// en: 'Processing'
	String get processing => 'Processing';

	/// en: 'Declined'
	String get declined => 'Declined';

	/// en: 'Request failed'
	String get requestFailed => 'Request failed';

	/// en: '4K requested'
	String get requested4k => '4K requested';

	/// en: '${available}/${total} seasons'
	String seasonsAvailable({required Object available, required Object total}) => '${available}/${total} seasons';

	/// en: 'Ep ${episode} in ${duration}'
	String nextEpisodeIn({required Object episode, required Object duration}) => 'Ep ${episode} in ${duration}';

	/// en: 'Next in ${duration}'
	String nextAiringIn({required Object duration}) => 'Next in ${duration}';

	/// en: '${n} eps'
	String episodesShort({required Object n}) => '${n} eps';

	/// en: '${n} min/ep'
	String minutesPerEpisode({required Object n}) => '${n} min/ep';

	/// en: '18+'
	String get adult => '18+';
}

// Path: explore.stats
class Translations$explore$stats$en {
	Translations$explore$stats$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '${n} listed'
	String listed({required Object n}) => '${n} listed';

	/// en: '${n} watched today'
	String viewersDay({required Object n}) => '${n} watched today';

	/// en: '${n} watched this week'
	String viewersWeek({required Object n}) => '${n} watched this week';

	/// en: '${n} watched this month'
	String viewersMonth({required Object n}) => '${n} watched this month';

	/// en: '${n} watched this year'
	String viewersYear({required Object n}) => '${n} watched this year';

	/// en: '${n} viewers'
	String viewersAllTime({required Object n}) => '${n} viewers';

	/// en: '${n} planning to watch'
	String planning({required Object n}) => '${n} planning to watch';

	/// en: '${n} favorites'
	String favorited({required Object n}) => '${n} favorites';

	/// en: '${percent} dropped it'
	String dropRate({required Object percent}) => '${percent} dropped it';

	/// en: '(one) {${n} comment} (other) {${n} comments}'
	String comments({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} comment',
		other: '${n} comments',
	);

	/// en: '${n} votes'
	String votes({required Object n}) => '${n} votes';

	/// en: '${n} watching it'
	String watching({required Object n}) => '${n} watching it';

	/// en: '${n} completed'
	String completed({required Object n}) => '${n} completed';

	/// en: '${n} on hold'
	String onHold({required Object n}) => '${n} on hold';

	/// en: '${n} dropped'
	String dropped({required Object n}) => '${n} dropped';
}

// Path: explore.season
class Translations$explore$season$en {
	Translations$explore$season$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Winter'
	String get winter => 'Winter';

	/// en: 'Spring'
	String get spring => 'Spring';

	/// en: 'Summer'
	String get summer => 'Summer';

	/// en: 'Fall'
	String get fall => 'Fall';

	/// en: '${season} ${year}'
	String withYear({required Object season, required Object year}) => '${season} ${year}';
}

// Path: explore.format
class Translations$explore$format$en {
	Translations$explore$format$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'TV'
	String get tv => 'TV';

	/// en: 'TV Short'
	String get tvShort => 'TV Short';

	/// en: 'Movie'
	String get movie => 'Movie';

	/// en: 'Special'
	String get special => 'Special';

	/// en: 'OVA'
	String get ova => 'OVA';

	/// en: 'ONA'
	String get ona => 'ONA';

	/// en: 'Music'
	String get music => 'Music';

	/// en: 'Other'
	String get other => 'Other';
}

// Path: explore.sourceMaterial
class Translations$explore$sourceMaterial$en {
	Translations$explore$sourceMaterial$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Original'
	String get original => 'Original';

	/// en: 'Manga'
	String get manga => 'Manga';

	/// en: 'Light novel'
	String get lightNovel => 'Light novel';

	/// en: 'Novel'
	String get novel => 'Novel';

	/// en: 'Visual novel'
	String get visualNovel => 'Visual novel';

	/// en: 'Game'
	String get game => 'Game';

	/// en: 'Web comic'
	String get webComic => 'Web comic';

	/// en: 'Music'
	String get musicRelease => 'Music';

	/// en: 'Other'
	String get otherMedia => 'Other';
}

// Path: explore.creditRole
class Translations$explore$creditRole$en {
	Translations$explore$creditRole$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Actor'
	String get actor => 'Actor';

	/// en: 'Director'
	String get director => 'Director';

	/// en: 'Writer'
	String get writer => 'Writer';

	/// en: 'Producer'
	String get producer => 'Producer';

	/// en: 'Creator'
	String get creator => 'Creator';

	/// en: 'Composer'
	String get composer => 'Composer';
}

// Path: explore.relation
class Translations$explore$relation$en {
	Translations$explore$relation$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Prequel'
	String get prequel => 'Prequel';

	/// en: 'Sequel'
	String get sequel => 'Sequel';

	/// en: 'Side story'
	String get sideStory => 'Side story';

	/// en: 'Spin-off'
	String get spinOff => 'Spin-off';

	/// en: 'Alternative version'
	String get alternativeVersion => 'Alternative version';

	/// en: 'Summary'
	String get summary => 'Summary';

	/// en: 'Parent story'
	String get parentStory => 'Parent story';

	/// en: 'Adaptation'
	String get adaptation => 'Adaptation';

	/// en: 'Related'
	String get other => 'Related';
}

// Path: explore.detail
class Translations$explore$detail$en {
	Translations$explore$detail$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Original title'
	String get originalTitle => 'Original title';

	/// en: 'Also known as'
	String get alsoKnownAs => 'Also known as';

	/// en: 'Studios'
	String get studios => 'Studios';

	/// en: 'Country'
	String get country => 'Country';

	/// en: 'Language'
	String get language => 'Language';

	/// en: 'Released'
	String get released => 'Released';

	/// en: 'On disc'
	String get physicalRelease => 'On disc';

	/// en: 'Ended'
	String get ended => 'Ended';

	/// en: 'Added ${date}'
	String addedOn({required Object date}) => 'Added ${date}';

	/// en: 'Your rating'
	String get yourRating => 'Your rating';

	/// en: 'Budget'
	String get budget => 'Budget';

	/// en: 'Box office'
	String get revenue => 'Box office';

	/// en: 'Age guidance'
	String get contentAdvisory => 'Age guidance';

	/// en: 'Tags'
	String get tags => 'Tags';

	/// en: 'Show spoiler tags'
	String get revealSpoilerTags => 'Show spoiler tags';

	/// en: 'Links'
	String get links => 'Links';

	/// en: 'Watch on'
	String get watchOn => 'Watch on';

	/// en: 'Watch trailer'
	String get watchTrailer => 'Watch trailer';

	/// en: 'Open on ${site}'
	String openOn({required Object site}) => 'Open on ${site}';

	/// en: 'Crew'
	String get crew => 'Crew';

	/// en: 'Ratings'
	String get ratings => 'Ratings';

	/// en: 'Schedule'
	String get schedule => 'Schedule';

	/// en: '(one) {Recommended by ${n} user} (other) {Recommended by ${n} users}'
	String recommendedByUsers({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Recommended by ${n} user',
		other: 'Recommended by ${n} users',
	);

	/// en: 'Recommended by ${who}'
	String recommendedBy({required Object who}) => 'Recommended by ${who}';

	/// en: 'Favorited by ${who}'
	String favoritedBy({required Object who}) => 'Favorited by ${who}';

	/// en: '${n} not aired yet'
	String unairedEpisodes({required Object n}) => '${n} not aired yet';

	/// en: 'Recommended by ${percent} of viewers'
	String recommendedByPercent({required Object percent}) => 'Recommended by ${percent} of viewers';

	/// en: 'Related titles'
	String get relatedTitles => 'Related titles';

	/// en: 'Background'
	String get background => 'Background';

	/// en: 'Couldn't open the trailer on this device'
	String get trailerUnavailable => 'Couldn\'t open the trailer on this device';

	/// en: 'Couldn't open this link on this device'
	String get linkUnavailable => 'Couldn\'t open this link on this device';
}

// Path: liveTv.cableBox
class Translations$liveTv$cableBox$en {
	Translations$liveTv$cableBox$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Groups'
	String get groups => 'Groups';

	/// en: 'Favorites'
	String get favorites => 'Favorites';

	/// en: 'All channels'
	String get allChannels => 'All channels';

	/// en: 'No channels in this group'
	String get noChannelsInGroup => 'No channels in this group';

	/// en: 'All channels are hidden — turn some on in Settings → IPTV → Categories'
	String get allChannelsHidden => 'All channels are hidden — turn some on in Settings → IPTV → Categories';

	/// en: 'No favourite channels yet — long-press a channel and choose Add to Favorites'
	String get noFavoriteChannels => 'No favourite channels yet — long-press a channel and choose Add to Favorites';

	/// en: 'Search'
	String get search => 'Search';

	/// en: 'Search channels'
	String get searchChannels => 'Search channels';

	/// en: 'Search history'
	String get searchHistory => 'Search history';

	/// en: 'Speak to search'
	String get speakToSearch => 'Speak to search';

	/// en: 'No history'
	String get noHistory => 'No history';

	/// en: 'Channels'
	String get channels => 'Channels';

	/// en: 'Programs'
	String get programs => 'Programs';

	/// en: 'Program description'
	String get programDescription => 'Program description';

	/// en: 'Watch'
	String get watch => 'Watch';

	/// en: 'Watch from start'
	String get watchFromStart => 'Watch from start';

	/// en: 'Record'
	String get record => 'Record';

	/// en: 'Add to Favorites'
	String get addToFavorites => 'Add to Favorites';

	/// en: 'Remove from Favorites'
	String get removeFromFavorites => 'Remove from Favorites';

	/// en: 'Hide channel'
	String get hideChannel => 'Hide channel';

	/// en: 'Channel options'
	String get channelOptions => 'Channel options';

	/// en: 'Channel programmes'
	String get channelProgrammes => 'Channel programmes';

	/// en: 'Assign EPG'
	String get assignEpg => 'Assign EPG';

	/// en: 'Manage visibility'
	String get manageVisibility => 'Manage visibility';

	/// en: 'Recordings'
	String get recordings => 'Recordings';

	/// en: '${minutes} min'
	String minutesRemaining({required Object minutes}) => '${minutes} min';

	/// en: 'Long OK: open menu / Left: show groups / Hold Left: go back / Long Left at the edge: jump to now / F: favourite'
	String get firstRunHint => 'Long OK: open menu / Left: show groups / Hold Left: go back / Long Left at the edge: jump to now / F: favourite';

	/// en: 'No information'
	String get noInformation => 'No information';

	/// en: 'Watch fullscreen'
	String get watchFullscreen => 'Watch fullscreen';

	/// en: 'HTTP ${status}'
	String failedHttpStatus({required Object status}) => 'HTTP ${status}';

	/// en: 'Guide options'
	String get guideOptions => 'Guide options';

	/// en: 'Manage groups'
	String get manageGroups => 'Manage groups';

	/// en: 'Panel refused access'
	String get panelRefused => 'Panel refused access';

	/// en: 'No matches for "${query}"'
	String noMatches({required Object query}) => 'No matches for "${query}"';

	/// en: 'Group options'
	String get groupOptions => 'Group options';

	/// en: 'Program'
	String get programSection => 'Program';

	/// en: 'Channel'
	String get channelSection => 'Channel';

	/// en: 'Voice search isn't in this beta yet'
	String get voiceSearchNotInBeta => 'Voice search isn\'t in this beta yet';

	/// en: 'Not available'
	String get notAvailable => 'Not available';
}

// Path: liveTv.recordSettings
class Translations$liveTv$recordSettings$en {
	Translations$liveTv$recordSettings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Start early (seconds)'
	String get startEarly => 'Start early (seconds)';

	/// en: 'End late (seconds)'
	String get endLate => 'End late (seconds)';

	/// en: 'Only new episodes'
	String get newOnly => 'Only new episodes';

	/// en: 'Record on any channel'
	String get anyChannel => 'Record on any channel';

	/// en: 'Record at any time'
	String get anyTime => 'Record at any time';

	/// en: 'Skip episodes already in the library'
	String get skipInLibrary => 'Skip episodes already in the library';

	/// en: 'Episodes to keep'
	String get keepUpTo => 'Episodes to keep';

	/// en: '0 keeps every episode'
	String get keepUpToHint => '0 keeps every episode';
}

// Path: music.discography
class Translations$music$discography$en {
	Translations$music$discography$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Singles & EPs'
	String get singlesAndEps => 'Singles & EPs';

	/// en: 'Live'
	String get live => 'Live';

	/// en: 'Compilations'
	String get compilations => 'Compilations';
}

// Path: watchTogether.notices
class Translations$watchTogether$notices$en {
	Translations$watchTogether$notices$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '${name} pressed play'
	String pressedPlay({required Object name}) => '${name} pressed play';

	/// en: 'Playback started'
	String get playbackStarted => 'Playback started';

	/// en: '${name} paused'
	String paused({required Object name}) => '${name} paused';

	/// en: 'Playback paused'
	String get playbackPaused => 'Playback paused';

	/// en: '${name} jumped to ${position}'
	String jumpedTo({required Object name, required Object position}) => '${name} jumped to ${position}';

	/// en: 'Jumped to ${position}'
	String roomJumpedTo({required Object position}) => 'Jumped to ${position}';

	/// en: '${name} set the speed to ${speed}'
	String changedSpeed({required Object name, required Object speed}) => '${name} set the speed to ${speed}';

	/// en: 'Speed set to ${speed}'
	String speedChanged({required Object speed}) => 'Speed set to ${speed}';

	/// en: '${name} started ${title}'
	String startedMedia({required Object name, required Object title}) => '${name} started ${title}';

	/// en: 'Now playing ${title}'
	String mediaStarted({required Object title}) => 'Now playing ${title}';

	/// en: '${name} stopped the video'
	String stoppedMedia({required Object name}) => '${name} stopped the video';

	/// en: 'The video stopped'
	String get mediaStopped => 'The video stopped';

	/// en: 'Waiting for ${name}...'
	String waitingFor({required Object name}) => 'Waiting for ${name}...';

	/// en: 'Waiting for someone to catch up...'
	String get waitingForSomeone => 'Waiting for someone to catch up...';

	/// en: 'Finished'
	String get finished => 'Finished';

	/// en: '${name} is now the host'
	String hostChangedTo({required Object name}) => '${name} is now the host';

	/// en: 'You are now the host'
	String get youAreNowHost => 'You are now the host';

	/// en: '${name} joined'
	String joined({required Object name}) => '${name} joined';

	/// en: '${name} left'
	String left({required Object name}) => '${name} left';

	/// en: 'Only the host can control playback'
	String get controlRefused => 'Only the host can control playback';

	/// en: 'Some servers couldn't be searched for the room's video'
	String get searchFailed => 'Some servers couldn\'t be searched for the room\'s video';

	/// en: 'Press play to start'
	String get playBlocked => 'Press play to start';

	/// en: 'Couldn't share this video with the room'
	String get shareFailed => 'Couldn\'t share this video with the room';

	/// en: 'Downloads aren't shared with the room while their server is offline'
	String get downloadNotShared => 'Downloads aren\'t shared with the room while their server is offline';

	/// en: 'Couldn't open the room's video'
	String get openFailed => 'Couldn\'t open the room\'s video';
}

// Path: watchTogether.ended
class Translations$watchTogether$ended$en {
	Translations$watchTogether$ended$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'The host ended the room'
	String get ended => 'The host ended the room';

	/// en: 'You were removed from the room'
	String get kicked => 'You were removed from the room';

	/// en: 'The room expired'
	String get expired => 'The room expired';

	/// en: 'You joined this room on another device'
	String get replaced => 'You joined this room on another device';

	/// en: 'Lost the connection to the room'
	String get lost => 'Lost the connection to the room';
}

// Path: watchTogether.errors
class Translations$watchTogether$errors$en {
	Translations$watchTogether$errors$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'That isn't a room code. Codes have 6 letters and digits, without 0, 1, I, L or O.'
	String get invalidCode => 'That isn\'t a room code. Codes have 6 letters and digits, without 0, 1, I, L or O.';

	/// en: 'No room has that code. It may have ended.'
	String get roomNotFound => 'No room has that code. It may have ended.';

	/// en: 'That room is full.'
	String get roomFull => 'That room is full.';

	/// en: 'The host locked that room.'
	String get roomLocked => 'The host locked that room.';

	/// en: 'Watch Together is busy right now. Try again later.'
	String get relayFull => 'Watch Together is busy right now. Try again later.';

	/// en: 'Couldn't reach the Watch Together relay. Check your connection.'
	String get unreachable => 'Couldn\'t reach the Watch Together relay. Check your connection.';

	/// en: 'Too many attempts. Wait a moment and try again.'
	String get rateLimited => 'Too many attempts. Wait a moment and try again.';

	/// en: 'This version of PlenTV can't use the relay. Update the app.'
	String get clientBlocked => 'This version of PlenTV can\'t use the relay. Update the app.';

	/// en: 'Only the host can do that.'
	String get forbidden => 'Only the host can do that.';

	/// en: 'You're not in a room.'
	String get notInRoom => 'You\'re not in a room.';

	/// en: 'You're already in a room.'
	String get alreadyInRoom => 'You\'re already in a room.';

	/// en: 'Couldn't rejoin the room.'
	String get resumeFailed => 'Couldn\'t rejoin the room.';

	/// en: 'The relay doesn't support this.'
	String get unsupported => 'The relay doesn\'t support this.';

	/// en: 'Something went wrong. Try again.'
	String get generic => 'Something went wrong. Try again.';
}

// Path: downloads.backgroundWarning
class Translations$downloads$backgroundWarning$en {
	Translations$downloads$backgroundWarning$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Downloads will stop when you leave the app'
	String get bannerBlocked => 'Downloads will stop when you leave the app';

	/// en: 'Background downloads may be limited'
	String get bannerDegraded => 'Background downloads may be limited';

	/// en: 'Details'
	String get bannerAction => 'Details';

	/// en: 'Background downloads are blocked'
	String get sheetTitle => 'Background downloads are blocked';

	/// en: 'Background downloads may be limited'
	String get sheetTitleDegraded => 'Background downloads may be limited';

	/// en: 'Android is preventing PlenTV from downloading reliably in the background.'
	String get sheetIntro => 'Android is preventing PlenTV from downloading reliably in the background.';

	/// en: 'Your device is limiting when PlenTV can download in the background.'
	String get sheetIntroDegraded => 'Your device is limiting when PlenTV can download in the background.';

	/// en: 'PlenTV's background usage is restricted. Set its battery or background usage to "Unrestricted".'
	String get reasonBackgroundRestricted => 'PlenTV\'s background usage is restricted. Set its battery or background usage to "Unrestricted".';

	/// en: 'Android has put PlenTV in a restricted standby state. Set its battery usage to "Unrestricted".'
	String get reasonStandbyRestricted => 'Android has put PlenTV in a restricted standby state. Set its battery usage to "Unrestricted".';

	/// en: 'Download notifications are turned off, so progress and controls may be unavailable.'
	String get reasonDownloadChannelBlocked => 'Download notifications are turned off, so progress and controls may be unavailable.';

	/// en: 'Notifications are turned off. On Android 13 or newer, they are required for long background downloads.'
	String get reasonNotificationsDisabled => 'Notifications are turned off. On Android 13 or newer, they are required for long background downloads.';

	/// en: 'Data Saver is on, which blocks background downloads on mobile data. Downloads should still run on Wi-Fi.'
	String get reasonDataSaver => 'Data Saver is on, which blocks background downloads on mobile data. Downloads should still run on Wi-Fi.';

	/// en: 'Downloads repeatedly stopped while PlenTV was in the background. Check PlenTV's battery or background usage settings.'
	String get reasonOemUnknown => 'Downloads repeatedly stopped while PlenTV was in the background. Check PlenTV\'s battery or background usage settings.';

	/// en: 'Open settings'
	String get openSettings => 'Open settings';

	/// en: 'Device-specific help'
	String get stillNotWorking => 'Device-specific help';

	/// en: 'See steps for your device, or send a log from Settings › View Logs if the issue continues.'
	String get stillNotWorkingDescription => 'See steps for your device, or send a log from Settings › View Logs if the issue continues.';

	/// en: 'Downloads may not finish'
	String get dialogTitle => 'Downloads may not finish';

	/// en: 'Download anyway'
	String get dialogDownloadAnyway => 'Download anyway';

	/// en: 'Fix this first'
	String get dialogFixFirst => 'Fix this first';

	/// en: 'Background downloads'
	String get statusTile => 'Background downloads';

	/// en: 'Allowed to run in the background'
	String get statusOk => 'Allowed to run in the background';

	/// en: 'Blocked by system settings'
	String get statusBlocked => 'Blocked by system settings';

	/// en: 'Limited by system settings'
	String get statusDegraded => 'Limited by system settings';

	/// en: 'Not checked yet'
	String get statusUnknown => 'Not checked yet';

	/// en: 'Couldn't open system settings on this device'
	String get settingsUnavailable => 'Couldn\'t open system settings on this device';

	/// en: 'Couldn't open dontkillmyapp.com on this device'
	String get linkUnavailable => 'Couldn\'t open dontkillmyapp.com on this device';
}

// Path: downloads.groupings
class Translations$downloads$groupings$en {
	Translations$downloads$groupings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Library'
	String get library => 'Library';

	/// en: 'Collections'
	String get collections => 'Collections';
}

// Path: companionRemote.session
class Translations$companionRemote$session$en {
	Translations$companionRemote$session$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Starting remote server...'
	String get startingServer => 'Starting remote server...';

	/// en: 'Host Address'
	String get hostAddress => 'Host Address';

	/// en: 'Connected'
	String get connected => 'Connected';

	/// en: 'Remote server active'
	String get serverRunning => 'Remote server active';

	/// en: 'Remote server stopped'
	String get serverStopped => 'Remote server stopped';

	/// en: 'Mobile devices on your network can connect to this app'
	String get serverRunningDescription => 'Mobile devices on your network can connect to this app';

	/// en: 'Start the server to allow mobile devices to connect'
	String get serverStoppedDescription => 'Start the server to allow mobile devices to connect';

	/// en: 'Use your mobile device to control this app'
	String get usePhoneToControl => 'Use your mobile device to control this app';

	/// en: 'Start Server'
	String get startServer => 'Start Server';

	/// en: 'Stop Server'
	String get stopServer => 'Stop Server';

	/// en: 'Minimize'
	String get minimize => 'Minimize';

	/// en: 'Manual connection address:'
	String get manualAddressHint => 'Manual connection address:';
}

// Path: companionRemote.pairing
class Translations$companionRemote$pairing$en {
	Translations$companionRemote$pairing$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'PlenTV devices with the same Plex account appear here'
	String get discoveryDescription => 'PlenTV devices with the same Plex account appear here';

	/// en: '192.168.1.100:48632'
	String get hostAddressHint => '192.168.1.100:48632';

	/// en: 'Connecting...'
	String get connecting => 'Connecting...';

	/// en: 'Looking for devices...'
	String get searchingForDevices => 'Looking for devices...';

	/// en: 'No devices found on your network'
	String get noDevicesFound => 'No devices found on your network';

	/// en: 'Open PlenTV on desktop and use the same Wi-Fi'
	String get noDevicesHint => 'Open PlenTV on desktop and use the same Wi-Fi';

	/// en: 'Available Devices'
	String get availableDevices => 'Available Devices';

	/// en: 'Manual Connection'
	String get manualConnection => 'Manual Connection';

	/// en: 'Couldn't start secure connection. Sign in to Plex first.'
	String get cryptoInitFailed => 'Couldn\'t start secure connection. Sign in to Plex first.';

	/// en: 'Please enter host address'
	String get validationHostRequired => 'Please enter host address';

	/// en: 'Format must be IP:port (e.g., 192.168.1.100:48632)'
	String get validationHostFormat => 'Format must be IP:port (e.g., 192.168.1.100:48632)';

	/// en: 'Connection timed out. Use the same network on both devices.'
	String get connectionTimedOut => 'Connection timed out. Use the same network on both devices.';

	/// en: 'Device not found. Make sure PlenTV is running on the host.'
	String get sessionNotFound => 'Device not found. Make sure PlenTV is running on the host.';

	/// en: 'Authentication failed. Both devices need the same Plex account.'
	String get authFailed => 'Authentication failed. Both devices need the same Plex account.';

	/// en: 'Failed to connect: ${error}'
	String failedToConnect({required Object error}) => 'Failed to connect: ${error}';
}

// Path: companionRemote.remote
class Translations$companionRemote$remote$en {
	Translations$companionRemote$remote$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Do you want to disconnect from the remote session?'
	String get disconnectConfirm => 'Do you want to disconnect from the remote session?';

	/// en: 'Reconnecting...'
	String get reconnecting => 'Reconnecting...';

	/// en: 'Attempt ${current} of 5'
	String attemptOf({required Object current}) => 'Attempt ${current} of 5';

	/// en: 'Retry Now'
	String get retryNow => 'Retry Now';

	/// en: 'Remote'
	String get tabRemote => 'Remote';

	/// en: 'Play'
	String get tabPlay => 'Play';

	/// en: 'More'
	String get tabMore => 'More';

	/// en: 'Menu'
	String get menu => 'Menu';

	/// en: 'Tab Navigation'
	String get tabNavigation => 'Tab Navigation';

	/// en: 'Discover'
	String get tabDiscover => 'Discover';

	/// en: 'Libraries'
	String get tabLibraries => 'Libraries';

	/// en: 'Search'
	String get tabSearch => 'Search';

	/// en: 'Downloads'
	String get tabDownloads => 'Downloads';

	/// en: 'Settings'
	String get tabSettings => 'Settings';

	/// en: 'Previous'
	String get previous => 'Previous';

	/// en: 'Play/Pause'
	String get playPause => 'Play/Pause';

	/// en: 'Next'
	String get next => 'Next';

	/// en: 'Seek Back'
	String get seekBack => 'Seek Back';

	/// en: 'Stop'
	String get stop => 'Stop';

	/// en: 'Seek Fwd'
	String get seekForward => 'Seek Fwd';

	/// en: 'Volume'
	String get volume => 'Volume';

	/// en: 'Down'
	String get volumeDown => 'Down';

	/// en: 'Up'
	String get volumeUp => 'Up';

	/// en: 'Fullscreen'
	String get fullscreen => 'Fullscreen';

	/// en: 'Subtitles'
	String get subtitles => 'Subtitles';

	/// en: 'Audio'
	String get audio => 'Audio';

	/// en: 'Search on desktop...'
	String get searchHint => 'Search on desktop...';
}

// Path: companionRemote.errors
class Translations$companionRemote$errors$en {
	Translations$companionRemote$errors$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'No network interface found'
	String get noNetworkInterface => 'No network interface found';

	/// en: 'Authentication failed'
	String get authenticationFailed => 'Authentication failed';

	/// en: 'Failed to start remote server: ${error}'
	String serverStartFailed({required Object error}) => 'Failed to start remote server: ${error}';

	/// en: 'Failed to send remote command: ${error}'
	String commandFailed({required Object error}) => 'Failed to send remote command: ${error}';

	/// en: 'Timed out joining session'
	String get joinTimedOut => 'Timed out joining session';

	/// en: 'Failed to connect to any address'
	String get failedToConnectAnyAddress => 'Failed to connect to any address';

	/// en: 'Connection lost after ${attempts} attempts'
	String connectionLostAfterAttempts({required Object attempts}) => 'Connection lost after ${attempts} attempts';

	/// en: 'Connection lost'
	String get connectionLost => 'Connection lost';
}

// Path: services.names
class Translations$services$names$en {
	Translations$services$names$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Seerr'
	String get seerr => 'Seerr';

	/// en: 'MDBList'
	String get mdblist => 'MDBList';
}

// Path: services.deviceCode
class Translations$services$deviceCode$en {
	Translations$services$deviceCode$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Activate PlenTV on ${service}'
	String title({required Object service}) => 'Activate PlenTV on ${service}';

	/// en: 'Scan the QR code, or visit the address below and enter this code:'
	String get instructions => 'Scan the QR code, or visit the address below and enter this code:';

	/// en: 'Open ${service} to activate'
	String openToActivate({required Object service}) => 'Open ${service} to activate';

	/// en: 'Copy activation code'
	String get copyCode => 'Copy activation code';

	/// en: 'Waiting for authorization…'
	String get waitingForAuthorization => 'Waiting for authorization…';

	/// en: 'Code copied'
	String get codeCopied => 'Code copied';
}

// Path: services.pendingAuth
class Translations$services$pendingAuth$en {
	Translations$services$pendingAuth$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Copy sign-in URL'
	String get copyUrl => 'Copy sign-in URL';

	/// en: 'URL copied'
	String get urlCopied => 'URL copied';
}

// Path: services.libraryFilter
class Translations$services$libraryFilter$en {
	Translations$services$libraryFilter$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Library filter'
	String get title => 'Library filter';

	/// en: 'Syncing all libraries'
	String get subtitleAllSyncing => 'Syncing all libraries';

	/// en: 'Nothing syncing'
	String get subtitleNoneSyncing => 'Nothing syncing';

	/// en: '${count} blocked'
	String subtitleBlocked({required Object count}) => '${count} blocked';

	/// en: '${count} allowed'
	String subtitleAllowed({required Object count}) => '${count} allowed';

	/// en: 'Filter mode'
	String get mode => 'Filter mode';

	/// en: 'Blacklist'
	String get modeBlacklist => 'Blacklist';

	/// en: 'Whitelist'
	String get modeWhitelist => 'Whitelist';

	/// en: 'Sync every library except the ones checked below.'
	String get modeHintBlacklist => 'Sync every library except the ones checked below.';

	/// en: 'Sync only the libraries checked below.'
	String get modeHintWhitelist => 'Sync only the libraries checked below.';

	/// en: 'Libraries'
	String get libraries => 'Libraries';

	/// en: 'No libraries available'
	String get noLibraries => 'No libraries available';
}

// Path: iptv.favorites
class Translations$iptv$favorites$en {
	Translations$iptv$favorites$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'IPTV favourites'
	String get title => 'IPTV favourites';

	/// en: 'Live TV'
	String get liveTv => 'Live TV';

	/// en: 'Movies'
	String get movies => 'Movies';

	/// en: 'TV / Series'
	String get tvSeries => 'TV / Series';

	/// en: 'Nothing favourited yet'
	String get empty => 'Nothing favourited yet';

	/// en: 'Tap the heart on a channel, movie or show to keep it here.'
	String get emptyHint => 'Tap the heart on a channel, movie or show to keep it here.';

	/// en: 'That channel is no longer available'
	String get channelUnavailable => 'That channel is no longer available';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'app.title' => 'PlenTV',
			'appIcon.title' => 'App icon',
			'appIcon.defaultIcon' => 'Default',
			'appIcon.current' => 'Current icon',
			'appIcon.locked' => 'Supporter perk',
			'appIcon.lockedHint' => 'Alternate icons are a Supporter perk.',
			'appIcon.changeFailed' => 'Couldn\'t change the app icon',
			'appIcon.launcherHint' => 'The new icon appears on your home screen once you leave PlenTV.',
			'appIcon.tvLauncherHint' => 'The new banner appears once you leave PlenTV. Android TV can keep showing the old one until the TV restarts.',
			'appIcon.names.midnight' => 'Midnight',
			'appIcon.names.ember' => 'Ember',
			'appIcon.names.paper' => 'Paper',
			'appIcon.names.oled' => 'OLED',
			'appIcon.names.line' => 'Line',
			'appIcon.names.ocean' => 'Ocean',
			'appIcon.names.ultraviolet' => 'Ultraviolet',
			'appIcon.names.matcha' => 'Matcha',
			'appIcon.names.sunset' => 'Sunset',
			'appIcon.names.gold' => 'Gold',
			'appIcon.names.titanium' => 'Titanium',
			'appIcon.names.glass' => 'Glass',
			'appIcon.names.crt' => 'CRT',
			'appIcon.names.vhs' => 'VHS',
			'appIcon.names.synthwave' => 'Synthwave',
			'appIcon.names.pixel' => 'Pixel',
			'appIcon.names.neon' => 'Neon',
			'appIcon.names.sticker' => 'Sticker',
			'appIcon.names.ticket' => 'Ticket',
			'appIcon.names.pop' => 'Pop',
			'appIcon.names.strata' => 'Strata',
			'appIcon.names.facet' => 'Facet',
			'appIcon.names.tilde' => 'Tilde',
			'auth.signInWithPlex' => 'Sign in with Plex',
			'auth.showQRCode' => 'Show QR Code',
			'auth.authenticate' => 'Authenticate',
			'auth.authenticationTimeout' => 'Authentication timed out. Please try again.',
			'auth.scanQRToSignIn' => 'Scan this QR code to sign in',
			'auth.waitingForAuth' => 'Waiting for authentication...\nSign in from your browser.',
			'auth.useBrowser' => 'Use browser',
			'auth.or' => 'or',
			'auth.connectToMediaBrowser' => ({required Object product}) => 'Connect to ${product}',
			'auth.quickConnect' => 'Quick Connect',
			'auth.useQuickConnect' => 'Use Quick Connect',
			'auth.quickConnectInstructions' => 'Open Quick Connect in Jellyfin and enter this code.',
			'auth.quickConnectWaiting' => 'Waiting for approval…',
			'auth.quickConnectCancel' => 'Cancel',
			'auth.quickConnectExpired' => 'Quick Connect expired. Try again.',
			'auth.localDataRecoveryRequired' => 'PlenTV could not safely recover local sign-in and pending playback data. Please sign in again.',
			'auth.pinCheckRejected' => 'The Plex PIN check was rejected',
			'common.cancel' => 'Cancel',
			'common.save' => 'Save',
			'common.close' => 'Close',
			'common.clear' => 'Clear',
			'common.reset' => 'Reset',
			'common.later' => 'Later',
			'common.submit' => 'Submit',
			'common.confirm' => 'Confirm',
			'common.retry' => 'Retry',
			'common.undo' => 'Undo',
			'common.logout' => 'Log out',
			'common.unknown' => 'Unknown',
			'common.refresh' => 'Refresh',
			'common.yes' => 'Yes',
			'common.no' => 'No',
			'common.delete' => 'Delete',
			'common.edit' => 'Edit',
			'common.shuffle' => 'Shuffle',
			'common.addTo' => 'Add to...',
			'common.createNew' => 'Create new',
			'common.connect' => 'Connect',
			'common.disconnect' => 'Disconnect',
			'common.play' => 'Play',
			'common.pause' => 'Pause',
			'common.resume' => 'Resume',
			'common.error' => 'Error',
			'common.search' => 'Search',
			'common.home' => 'Home',
			'common.back' => 'Back',
			'common.settings' => 'Settings',
			'common.mute' => 'Mute',
			'common.ok' => 'OK',
			'common.off' => 'Off',
			'common.options' => 'Options',
			'common.seasonNumber' => ({required Object number}) => 'Season ${number}',
			'common.episodeNumberTitle' => ({required Object number, required Object title}) => 'Episode ${number} - ${title}',
			'common.chapterNumber' => ({required Object number}) => 'Chapter ${number}',
			'common.reconnect' => 'Reconnect',
			'common.viewAll' => 'View All',
			'common.checkingNetwork' => 'Checking network...',
			'common.loadingServers' => 'Loading servers...',
			'common.connectingToServers' => 'Connecting to servers...',
			'common.startingOfflineMode' => 'Starting offline mode...',
			'common.loading' => 'Loading...',
			'common.fullscreen' => 'Fullscreen',
			'common.exitFullscreen' => 'Exit fullscreen',
			'common.pressBackAgainToExit' => 'Press back again to exit',
			'common.ratingSource.critic' => 'Critics',
			'common.ratingSource.audience' => 'Audience',
			'common.ratingSource.imdb' => 'IMDb',
			'common.ratingSource.tmdb' => 'TMDB',
			'common.ratingSource.rottenTomatoes' => 'Rotten Tomatoes',
			'common.ratingSource.rottenTomatoesCritic' => 'Rotten Tomatoes critics',
			'common.ratingSource.rottenTomatoesAudience' => 'Rotten Tomatoes audience',
			'common.ratingSource.metacritic' => 'Metacritic',
			'common.ratingSource.letterboxd' => 'Letterboxd',
			'common.notAvailable' => 'N/A',
			'common.url' => 'URL',
			'common.letterKeys' => 'ABC',
			'common.mediaKind.movie' => 'Movie',
			'common.mediaKind.show' => 'Show',
			'common.mediaKind.season' => 'Season',
			'common.mediaKind.episode' => 'Episode',
			'common.mediaKind.artist' => 'Artist',
			'common.mediaKind.album' => 'Album',
			'common.mediaKind.track' => 'Track',
			'common.mediaKind.collection' => 'Collection',
			'common.mediaKind.playlist' => 'Playlist',
			'common.mediaKind.clip' => 'Clip',
			'common.mediaKind.photo' => 'Photo',
			'common.mediaKind.folder' => 'Folder',
			'screens.licenses' => 'Licenses',
			'screens.switchProfile' => 'Switch Profile',
			'screens.subtitleStyling' => 'Subtitle Styling',
			'screens.mpvConfig' => 'mpv.conf',
			'screens.logs' => 'Logs',
			'update.available' => 'Update Available',
			'update.versionAvailable' => ({required Object version}) => 'Version ${version} is available',
			'update.currentVersion' => ({required Object version}) => 'Current: ${version}',
			'update.skipVersion' => 'Skip This Version',
			'update.viewRelease' => 'View Release',
			'update.latestVersion' => 'You are on the latest version',
			'update.checkFailed' => 'Failed to check for updates',
			'update.downloadApk' => 'Download APK',
			'update.download' => 'Download',
			'update.downloading' => 'Downloading update…',
			'update.downloadProgress' => ({required Object downloaded, required Object total}) => '${downloaded} of ${total}',
			'update.downloadComplete' => 'Download complete',
			'update.install' => 'Install',
			'update.installing' => 'Installing…',
			'update.downloadCloseHint' => 'Closing cancels the download — progress is kept.',
			'update.releasePageUnavailable' => 'Couldn\'t open the release page on this device.',
			'update.inAppDownloadHint' => 'PlenTV downloads the APK itself. When it finishes, tap Install — it installs over the current PlenTV.',
			'update.installUpdateHint' => 'Installs over the current PlenTV. You may be asked to allow “Install unknown apps” for PlenTV first.',
			'update.downloadFailed' => 'The download failed. Check your connection and try again.',
			'update.downloadCancelled' => 'Download cancelled — progress kept. Tap Download to resume.',
			'update.installUnavailable' => 'This device couldn\'t open the installer. Open the release page to download the APK instead.',
			'update.noApkAttached' => 'This release has no APK attached yet — open the release page for details.',
			'update.noApkForDevice' => 'This update has no build for this device — open the release page to get the right one.',
			'update.installApkHint' => 'Your browser will download the APK. Open the download, and allow “Install unknown apps” for your browser if asked — it installs over the current PlenTV.',
			'update.releaseNotes' => 'What’s new',
			'supporter.title' => 'PlenTV Supporter',
			'supporter.intro' => 'A one-time purchase that supports PlenTV\'s development and unlocks cosmetic extras:',
			'supporter.presetThemes' => 'Preset themes',
			'supporter.presetThemesDescription' => 'Ember, Glacier, Forest, Plum and Paper',
			'supporter.customTheme' => 'Custom theme',
			'supporter.customThemeDescription' => 'Pick every color yourself',
			'supporter.appIcons' => 'App icons',
			'supporter.appIconsDescription' => 'Choose an alternate PlenTV icon',
			'supporter.buy' => ({required Object price}) => 'Buy for ${price}',
			'supporter.loadingPrice' => 'Loading price...',
			'supporter.restore' => 'Restore Purchases',
			'supporter.pending' => 'Your purchase is waiting for payment or approval. The extras unlock as soon as the store completes it.',
			'supporter.thankYouTitle' => 'Thank you for supporting PlenTV',
			'supporter.thankYouBody' => 'Your Supporter extras are unlocked.',
			'supporter.tileSubtitle' => 'Unlock themes and app icons with a one-time purchase',
			'supporter.tileSubtitleThemesOnly' => 'Unlock themes with a one-time purchase',
			'supporter.tileUnlocked' => 'Thank you for your support',
			'supporter.errors.storeUnavailable' => 'Purchases aren\'t available. Check that you\'re signed in to the store and purchases are allowed on this device.',
			'supporter.errors.productNotFound' => 'The Supporter purchase isn\'t available in your store right now.',
			'supporter.errors.productQueryFailed' => 'Couldn\'t load the price. Check your connection and try again.',
			'supporter.errors.purchaseFailed' => 'The purchase didn\'t go through. Try again.',
			'supporter.errors.restoreFailed' => 'Couldn\'t reach the store to restore your purchase. Try again.',
			'supporter.errors.nothingToRestore' => 'No Supporter purchase was found for this store account.',
			'settings.title' => 'Settings',
			'settings.language' => 'Language',
			'settings.theme' => 'Theme',
			'settings.appearance' => 'Appearance',
			'settings.videoPlayback' => 'Video Playback',
			'settings.videoPlaybackDescription' => 'Configure playback behavior',
			'settings.advanced' => 'Advanced',
			'settings.episodePosterMode' => 'Episode Poster Style',
			'settings.seriesPoster' => 'Series Poster',
			'settings.seasonPoster' => 'Season Poster',
			'settings.episodeThumbnail' => 'Thumbnail',
			'settings.showHeroSectionDescription' => 'Display featured content carousel on home screen',
			'settings.superSpoof' => 'Super Spoof',
			'settings.superSpoofDescription' => 'Make provider requests look like a generic player, to work around Wi-Fi networks that block the app. Off by default — turn it on only if your provider keeps refusing the app.',
			'settings.superSpoofUserAgent' => 'Super Spoof User-Agent',
			'settings.superSpoofUserAgentOff' => 'Off — use the normal User-Agent',
			'settings.superSpoofHeaders' => 'Spoof request headers',
			'settings.superSpoofHeadersDescription' => 'Send generic-player request headers along with the disguised User-Agent.',
			'settings.superSpoofStreams' => 'Spoof streams and artwork too',
			'settings.superSpoofStreamsDescription' => 'Use the same disguise for video streams and poster art, not just catalog and guide requests.',
			'settings.superSpoofTransport' => 'Spoof transport',
			'settings.superSpoofTransportDart' => 'Dart (the app\'s own)',
			'settings.superSpoofTransportIpv4' => 'IPv4-only',
			'settings.superSpoofTransportCronet' => 'Chrome (Cronet)',
			'settings.superSpoofTransportPlatform' => 'Platform (Android)',
			'settings.iptvLiveTs' => 'Request live TV as MPEG-TS',
			'settings.iptvLiveTsDescription' => 'Live channels come as .ts streams like other TV apps instead of HLS playlists. Off by default; try it if live TV still gets refused on your Wi-Fi.',
			'settings.preferIpv4' => 'Prefer IPv4',
			'settings.preferIpv4Description' => 'Provider requests connect over IPv4 only, like the Fire Stick, instead of the phone\'s IPv6 connection. Off by default; try it if your provider still refuses the app on your Wi-Fi. When it\'s on, it wins over the Super Spoof transport choice.',
			'settings.warpVpn' => 'VPN (WARP)',
			'settings.warpVpnDescription' => 'Route the app\'s own provider requests through Cloudflare\'s free WARP network, so they come from a different address. Only the app\'s provider traffic goes through it — nothing else on the phone. Off by default.',
			'settings.warpVpnStateStarting' => 'Starting…',
			'settings.warpVpnStateOn' => 'On — provider traffic goes through WARP',
			'settings.warpVpnStateFailed' => 'Failed to start — provider requests are going out directly',
			'settings.warpTermsTitle' => 'Cloudflare WARP terms',
			'settings.warpTermsBody' => 'Turning this on signs the app up for a free WARP account with Cloudflare, and routes the app\'s own provider requests through Cloudflare\'s WARP network. Your provider requests will come from a Cloudflare address instead of your home address, and Cloudflare will see that traffic pass through its network. Only the app\'s provider traffic goes through it — nothing else on the phone. Cloudflare\'s WARP terms and privacy policy apply; you can read them in full before you decide.',
			'settings.warpTermsReadTerms' => 'Read Cloudflare\'s WARP terms',
			'settings.warpTermsReadPrivacy' => 'Read Cloudflare\'s privacy policy',
			'settings.warpTermsAccept' => 'I accept',
			'settings.warpTermsDecline' => 'Not now',
			'settings.warpTermsRequired' => 'The VPN stays off until you accept Cloudflare\'s terms.',
			'settings.warpTransport' => 'Tunnel transport',
			'settings.warpTransportMasque' => 'MASQUE (port 443)',
			'settings.warpTransportWireguard' => 'WireGuard (UDP 2408)',
			'settings.warpMasqueVhttp' => 'MASQUE transport',
			'settings.warpMasqueVhttpAuto' => 'Auto (H3, fall back to H2)',
			'settings.warpMasqueVhttpH3' => 'H3 (QUIC)',
			'settings.warpMasqueVhttpH2' => 'H2 (TCP 443)',
			'settings.resetWarpRegistration' => 'Reset WARP registration',
			'settings.resetWarpRegistrationDescription' => 'Sign up for a fresh free WARP account, replacing the current one. Only use this if the tunnel still won\'t connect — a fresh sign-up gets a new account, a new ID and new keys. If it fails, the current account stays put.',
			'settings.resetWarpRegistrationSuccess' => 'WARP registration reset — turn the VPN on to use the fresh account.',
			'settings.resetWarpRegistrationRateLimited' => 'Cloudflare said too many sign-ups — wait a minute and try again.',
			'settings.resetWarpRegistrationFailed' => 'The fresh sign-up failed — the current account is still there.',
			'settings.secondsLabel' => 'Seconds',
			'settings.minutesLabel' => 'Minutes',
			'settings.secondsShort' => 's',
			'settings.minutesShort' => 'm',
			'settings.durationHint' => ({required Object min, required Object max}) => 'Enter duration (${min}-${max})',
			'settings.systemTheme' => 'System',
			'settings.lightTheme' => 'Light',
			'settings.darkTheme' => 'Dark',
			'settings.oledTheme' => 'OLED',
			'settings.emberTheme' => 'Ember',
			'settings.glacierTheme' => 'Glacier',
			'settings.forestTheme' => 'Forest',
			'settings.plumTheme' => 'Plum',
			'settings.paperTheme' => 'Paper',
			'settings.libraryDensity' => 'Library Density',
			'settings.displayScale' => 'Display Scale',
			'settings.compact' => 'Compact',
			'settings.comfortable' => 'Comfortable',
			'settings.gridSpacing' => 'Grid Spacing',
			'settings.gridSpacingTight' => 'Tight',
			'settings.gridSpacingNormal' => 'Normal',
			'settings.gridSpacingSpacious' => 'Spacious',
			'settings.tvCornerSpotlightBackdrop' => 'Corner Spotlight Backdrop',
			'settings.tvCornerSpotlightBackdropDescription' => 'Show spotlight artwork in the top-right corner instead of filling the screen',
			'settings.viewMode' => 'View Mode',
			'settings.gridView' => 'Grid',
			'settings.listView' => 'List',
			'settings.showHeroSection' => 'Show Hero Section',
			'settings.continueWatchingAction' => 'Continue Watching Action',
			'settings.continueWatchingPlay' => 'Play',
			'settings.continueWatchingDetails' => 'Open Details',
			'settings.episodeAction' => 'Episode Action',
			'settings.episodePlay' => 'Play',
			'settings.episodeDetails' => 'Open Details',
			'settings.useGlobalHubs' => 'Use Home Layout',
			'settings.useGlobalHubsDescription' => 'Show unified home hubs. Otherwise use library recommendations.',
			'settings.showServerNameOnHubs' => 'Show Server Name on Hubs',
			'settings.showServerNameOnHubsDescription' => 'Always show server names in hub titles.',
			'settings.groupLibrariesByServer' => 'Group Libraries by Server',
			'settings.groupLibrariesByServerDescription' => 'Group sidebar libraries under each media server.',
			'settings.alwaysKeepSidebarOpen' => 'Always Keep Sidebar Open',
			'settings.alwaysKeepSidebarOpenDescription' => 'Sidebar stays expanded and content area adjusts to fit',
			'settings.showUnwatchedCount' => 'Show Unwatched Count',
			'settings.showUnwatchedCountDescription' => 'Display unwatched episode count on shows and seasons',
			'settings.showWatchedIndicators' => 'Show Watched Indicators',
			'settings.showWatchedIndicatorsDescription' => 'Display a checkmark on watched movies, shows, and episodes',
			'settings.showEpisodeNumberOnCards' => 'Show Episode Number on Cards',
			'settings.showEpisodeNumberOnCardsDescription' => 'Show season and episode number on episode cards',
			'settings.showSeasonPostersOnTabs' => 'Show Season Posters on Tabs',
			'settings.showSeasonPostersOnTabsDescription' => 'Show each season\'s poster above its tab',
			'settings.tvFullCardLayout' => 'Full TV Cards',
			'settings.tvFullCardLayoutDescription' => 'Use image-only TV cards with actor names overlaid',
			'settings.focusGlow' => 'Focus Glow',
			'settings.focusGlowDescription' => 'Draw a soft glow around the focused card',
			'settings.visualEffects' => 'Visual Effects',
			'settings.visualEffectsAuto' => 'Auto',
			'settings.visualEffectsAutoDescription' => 'Reduce effects automatically on low-power devices',
			'settings.visualEffectsFull' => 'Full',
			'settings.visualEffectsReduced' => 'Reduced',
			'settings.visualEffectsReducedDescription' => 'Fewer animations and lower-resolution artwork',
			'settings.hideSpoilers' => 'Hide Spoilers for Unwatched Episodes',
			'settings.hideSpoilersDescription' => 'Blur thumbnails and descriptions for unwatched episodes',
			'settings.playerBackend' => 'Player Backend',
			'settings.exoPlayer' => 'ExoPlayer',
			'settings.mpv' => 'mpv',
			'settings.hardwareDecoding' => 'Hardware Decoding',
			'settings.hardwareDecodingDescription' => 'Use hardware acceleration when available',
			'settings.liveLowLatencyZapping' => 'Live low-latency zapping',
			'settings.liveLowLatencyZappingDescription' => 'Switch live channels faster by buffering less before playback starts. May stutter on slow or unstable Wi-Fi.',
			'settings.clearDecoderMemo' => 'Clear saved decoder choices',
			'settings.clearDecoderMemoDescription' => 'Forget which live channels start on the software video output instead of the hardware plane',
			'settings.clearDecoderMemoDone' => 'Saved decoder choices cleared',
			'settings.playbackBuffer' => 'Playback Buffer',
			'settings.playbackBufferAuto' => 'Auto (Recommended)',
			'settings.playbackBufferLarge' => 'Large',
			'settings.playbackBufferExtraLarge' => 'Extra Large',
			'settings.playbackBufferDescription' => 'Buffer more against unstable connections. Also limited by Buffer Size.',
			'settings.defaultQualityTitle' => 'Default Quality',
			'settings.cellularQualityTitle' => 'Default Quality on Cellular',
			'settings.cellularQualitySameAsDefault' => 'Same as Default Quality',
			'settings.directPlayCoveredQuality' => 'Play Smaller Videos at Original Quality',
			'settings.directPlayCoveredQualityDescription' => 'Direct play videos already within the quality limit instead of transcoding them',
			'settings.videoCodecs' => 'Video Codecs',
			'settings.videoCodecsDescription' => 'Unchecked codecs are transcoded by the server',
			'settings.videoCodecsAlwaysAccepted' => 'Always accepted',
			'settings.musicQualityTitle' => 'Music Quality',
			'settings.subtitleStyling' => 'Subtitle Styling',
			'settings.subtitleStylingDescription' => 'Customize subtitle appearance',
			'settings.smallSkipDuration' => 'Small Skip Duration',
			'settings.largeSkipDuration' => 'Large Skip Duration',
			'settings.rewindOnResume' => 'Rewind on Resume',
			'settings.secondsUnit' => ({required Object seconds}) => '${seconds} seconds',
			'settings.defaultSleepTimer' => 'Default Sleep Timer',
			'settings.minutesUnit' => ({required Object minutes}) => '${minutes} minutes',
			'settings.rememberTrackSelections' => 'Remember track selections per show/movie',
			'settings.rememberTrackSelectionsDescription' => 'Remember audio and subtitle choices per title',
			'settings.rememberTrackSelectionsBackendRule' => 'Plex saves each choice on the server per file; Jellyfin also turns on the account\'s Remember selections; Emby is not supported',
			'settings.followServerTrackSelections' => 'Use server\'s per-episode track selections',
			'settings.followServerTrackSelectionsDescription' => 'On episode change, apply the audio and subtitles selected on the server instead of carrying over the current choice',
			'settings.resumeMusicOnLaunch' => 'Remember music session',
			'settings.resumeMusicOnLaunchDescription' => 'Reopen the last song paused where it left off when the app starts',
			'settings.showChapterMarkersOnTimeline' => 'Show chapter markers on seek bar',
			'settings.showChapterMarkersOnTimelineDescription' => 'Segment the seek bar at chapter boundaries',
			'settings.specialsOrdering' => 'Specials in episode order',
			'settings.specialsOrderingDescription' => 'Where specials play in a show\'s watch order',
			'settings.specialsOrderingServer' => 'Follow server order',
			'settings.specialsOrderingAirDate' => 'Interleave by air date',
			'settings.specialsOrderingLast' => 'After regular seasons',
			'settings.clickVideoTogglesPlayback' => 'Click on video to toggle play/pause',
			'settings.clickVideoTogglesPlaybackDescription' => 'Click video to play/pause instead of showing controls.',
			'settings.videoPlayerControls' => 'Video Player Controls',
			'settings.keyboardShortcuts' => 'Keyboard Shortcuts',
			'settings.keyboardShortcutsDescription' => 'Customize keyboard shortcuts',
			'settings.videoPlayerNavigation' => 'Video Player Navigation',
			'settings.videoPlayerNavigationDescription' => 'Use arrow keys to navigate video player controls',
			'settings.watchTogetherRelay' => 'Watch Together Relay',
			'settings.watchTogetherRelayDescription' => 'Public Open Watch Party relays unless you set your own',
			'settings.watchTogetherRelayHint' => 'https://my-relay.example.com',
			'settings.watchTogetherRelayInvalid' => 'Enter a valid HTTP or HTTPS relay base URL.',
			'settings.lastCrash' => 'Last crash',
			'settings.lastCrashNone' => 'No Dart error recorded — if the app still crashed, the crash is outside Dart code',
			'settings.lastCrashAbnormalExit' => 'The app did not shut down cleanly last time, and no Dart error was recorded — if it crashed, the crash is likely outside Dart code',
			'settings.lastCrashLoading' => 'Checking for a recorded crash…',
			'settings.lastCrashClear' => 'Clear',
			'settings.lastCrashClearTitle' => 'Clear crash history?',
			'settings.lastCrashClearMessage' => 'Delete all recorded crashes? This can\'t be undone.',
			'settings.lastCrashCleared' => 'Crash history cleared.',
			'settings.lastCrashClearLastTitle' => 'Clear last crash?',
			'settings.lastCrashClearLastMessage' => 'Delete the recorded last crash? This can\'t be undone.',
			'settings.lastCrashLastCleared' => 'Last crash cleared.',
			'settings.lastCrashHistory' => 'Crash history',
			'settings.viewLogs' => 'View Logs',
			'settings.viewLogsDescription' => 'View application logs',
			'settings.clearImageCache' => 'Clear Image Cache',
			'settings.clearImageCacheDescription' => 'Clear cached artwork and thumbnails. Images may load slower until downloaded again.',
			'settings.clearImageCacheSuccess' => 'Image cache cleared successfully',
			'settings.resetSettings' => 'Reset Settings',
			'settings.resetSettingsDescription' => 'Restore default settings. This can\'t be undone.',
			'settings.resetSettingsSuccess' => 'Settings reset successfully',
			'settings.backup' => 'Backup',
			'settings.exportForkBackup' => 'Back up everything',
			'settings.exportForkBackupDescription' => 'Save all settings, connections, favourites and guide data to one file',
			'settings.exportForkBackupWarningTitle' => 'Keep this file private',
			'settings.exportForkBackupWarning' => 'This backup file contains your logins. Keep it private — never share it, and never upload it anywhere.',
			'settings.exportForkBackupSuccess' => 'Backup saved',
			'settings.importForkBackup' => 'Restore a backup',
			'settings.importForkBackupDescription' => 'Restore everything from a backup file',
			'settings.importForkBackupConfirm' => 'This will replace your current connections, settings, favourites and guide data with the backup. Continue?',
			'settings.importForkBackupInvalidFile' => 'This file isn\'t a valid PlenTV backup',
			'settings.importForkBackupSummaryTitle' => 'Backup restored',
			'settings.importForkBackupSummary' => ({required Object connections, required Object profiles, required Object settings, required Object guideSettings, required Object guideStores, required Object favourites, required Object resume, required Object hidden}) => '${connections} connections · ${profiles} profiles · ${settings} settings · ${guideSettings} guide settings · ${guideStores} guide stores · ${favourites} favourites · ${resume} watch positions · ${hidden} hidden channels',
			'settings.importForkBackupSkipped' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 item could not be restored', other: '${count} items could not be restored', ), 
			'settings.importForkBackupActiveProfile' => 'Active profile restored',
			'settings.importForkBackupNoActiveProfile' => 'No active profile in the backup',
			'settings.importForkBackupCatalogNote' => 'The catalog (channels, movies and series) was not in the backup. It reloads on its own after the restore — give it a moment.',
			'settings.importForkBackupOpenIptvSettings' => 'Open Live TV settings',
			'settings.shortcutsReset' => 'Shortcuts reset to defaults',
			'settings.resetShortcutsConfirm' => 'This will replace your custom shortcuts with the defaults. Continue?',
			'settings.about' => 'About',
			'settings.aboutDescription' => 'App information and licenses',
			'settings.updates' => 'Updates',
			'settings.updateAvailable' => 'Update Available',
			'settings.checkForUpdates' => 'Check for Updates',
			'settings.autoCheckUpdatesOnStartup' => 'Automatically check for updates on startup',
			'settings.autoCheckUpdatesOnStartupDescription' => 'Notify when an update is available at launch',
			'settings.viewReleasesOnGitHub' => 'View releases on GitHub',
			'settings.validationErrorEnterNumber' => 'Please enter a valid number',
			'settings.validationErrorDuration' => ({required Object min, required Object max, required Object unit}) => 'Duration must be between ${min} and ${max} ${unit}',
			'settings.shortcutAlreadyAssigned' => ({required Object action}) => 'Shortcut already assigned to ${action}',
			'settings.shortcutUpdated' => ({required Object action}) => 'Shortcut updated for ${action}',
			'settings.saveFailed' => 'Could not save changes. Try again.',
			'settings.autoPlayAndSkip' => 'Auto-Play & Skip',
			'settings.autoPlayNextEpisode' => 'Auto-Play Next Episode',
			'settings.autoPlayNextEpisodeDescription' => 'Start the next episode automatically when one ends',
			'settings.shuffleStartsFromBeginning' => 'Shuffle Starts at Beginning',
			'settings.shuffleStartsFromBeginningDescription' => 'Start each episode at the beginning when shuffling instead of resuming',
			'settings.playNextCountdown' => 'Play Next Countdown',
			'settings.playNextCountdownImmediate' => 'Play immediately',
			'settings.skipIntroMode' => 'Skip Intro',
			'settings.skipIntroModeOffDescription' => 'Play intros normally without a skip button',
			'settings.skipIntroModeButtonDescription' => 'Show a skip button when an intro starts',
			'settings.skipIntroModeAutoDescription' => 'Skip intros automatically after the delay below',
			'settings.skipCreditsMode' => 'Skip Credits',
			'settings.skipCreditsModeOffDescription' => 'Play credits normally without a skip button',
			'settings.skipCreditsModeButtonDescription' => 'Show a skip button when credits start',
			'settings.skipCreditsModeAutoDescription' => 'Skip credits automatically and play the next episode',
			'settings.skipMarkerModeOff' => 'Off',
			'settings.skipMarkerModeButton' => 'Show button',
			'settings.skipMarkerModeAuto' => 'Automatic',
			'settings.forceSkipMarkerFallback' => 'Force Fallback Markers',
			'settings.forceSkipMarkerFallbackDescription' => 'Use chapter title patterns even when Plex has markers',
			'settings.autoSkipDelay' => 'Auto Skip Delay',
			'settings.autoSkipDelayDescription' => ({required Object seconds}) => 'Wait ${seconds} seconds before auto-skipping',
			'settings.introPattern' => 'Intro Marker Pattern',
			'settings.introPatternDescription' => 'Regex pattern to match intro markers in chapter titles',
			'settings.creditsPattern' => 'Credits Marker Pattern',
			'settings.creditsPatternDescription' => 'Regex pattern to match credits markers in chapter titles',
			'settings.invalidRegex' => 'Invalid regular expression',
			'settings.regex' => 'Regular expression',
			'settings.downloads' => 'Downloads',
			'settings.downloadLocationDescription' => 'Choose where to store downloaded content',
			'settings.downloadLocationDefault' => 'Default (App Storage)',
			'settings.downloadLocationCustom' => 'Custom Location',
			'settings.selectFolder' => 'Select Folder',
			'settings.resetToDefault' => 'Reset to Default',
			'settings.currentPath' => ({required Object path}) => 'Current: ${path}',
			'settings.downloadLocationChanged' => 'Download location changed',
			'settings.downloadLocationReset' => 'Download location reset to default',
			'settings.downloadLocationInvalid' => 'Selected folder is not writable',
			'settings.downloadLocationPickerUnavailable' => 'Folder selection is not available on this device',
			'settings.downloadOnWifiOnly' => 'Download on Wi-Fi only',
			'settings.downloadOnWifiOnlyDescription' => 'Prevent downloads when on cellular data',
			'settings.autoRemoveWatchedDownloads' => 'Auto-remove watched downloads',
			'settings.autoRemoveWatchedDownloadsDescription' => 'Delete watched downloads automatically',
			'settings.cellularDownloadBlocked' => 'Downloads are blocked on cellular. Use Wi-Fi or change the setting.',
			'settings.maxVolume' => 'Maximum Volume',
			'settings.maxVolumeDescription' => 'Allow volume boost above 100% for quiet media',
			'settings.maxVolumePercent' => ({required Object percent}) => '${percent}%',
			'settings.discordRichPresence' => 'Discord Rich Presence',
			'settings.discordRichPresenceDescription' => 'Show what you\'re watching on Discord',
			'settings.services' => 'Services',
			'settings.servicesDescription' => 'Connect MDBList and Seerr',
			'settings.manageLibrariesDescription' => 'Reorder and hide libraries',
			'settings.companionRemoteServer' => 'Companion Remote Server',
			'settings.companionRemoteServerDescription' => 'Allow mobile devices on your network to control this app',
			'settings.companionRemoteServerStartFailed' => 'Couldn\'t start the companion server',
			'settings.companionRemoteServerStopFailed' => 'Couldn\'t stop the companion server',
			'settings.autoPip' => 'Auto Picture-in-Picture',
			'settings.autoPipDescription' => 'Automatically enter picture-in-picture when you leave the app during playback',
			'settings.matchContentFrameRate' => 'Match Content Frame Rate',
			'settings.matchContentFrameRateDescription' => 'Match display refresh rate to video content',
			'settings.surfaceRenderMode' => 'Surface render mode (trial)',
			'settings.surfaceRenderModeDescription' => 'Renders the interface directly to a surface instead of a texture. Needs a restart. Turn off if menus, the mini-player, or picture-in-picture hide behind video.',
			'settings.storageAlmostFull' => 'Storage almost full — guide and artwork limited',
			'settings.storageAlmostFullDetail' => ({required Object free}) => '${free} free. Free some space to restore the full guide and artwork.',
			'settings.ui1080pMode' => '1080p interface mode (trial)',
			'settings.ui1080pModeDescription' => 'Runs menus and the guide at 1080p and switches up to 4K only while video plays. Turn off if the picture looks soft or the black flash bothers you.',
			'settings.matchContentResolution' => 'Match Content Resolution',
			'settings.matchContentResolutionDescription' => 'Switch the display to the video\'s native resolution so your TV handles upscaling. Menus and subtitles are upscaled too during playback',
			'settings.matchRefreshRate' => 'Match Refresh Rate',
			'settings.matchRefreshRateDescription' => 'Match display refresh rate in fullscreen',
			'settings.matchDynamicRange' => 'Match Dynamic Range',
			'settings.matchDynamicRangeDescription' => 'Switch HDR on for HDR content, then back to SDR',
			'settings.displaySwitchDelay' => 'Display Switch Delay',
			'settings.tunneledPlayback' => 'Tunneled Playback',
			'settings.tunneledPlaybackDescription' => 'Use video tunneling. Disable if HDR playback shows black video or motion stutters.',
			'settings.audioPassthrough' => 'Audio Passthrough',
			'settings.audioPassthroughDescription' => 'Send Dolby/DTS audio to your receiver or TV without re-encoding, preserving surround sound. Turn off if you have no sound.',
			'settings.audioPassthroughDescriptionApple' => 'Use Apple\'s native Dolby decoder for Dolby Digital Plus, including Atmos. DTS and TrueHD still play as multichannel PCM. Turn off if you have no sound.',
			'settings.audioPassthroughDescriptionAppleSpatial' => 'Use Apple\'s native Dolby decoder for Dolby Digital Plus, including Atmos. On iOS, iPadOS and tvOS 26 or later, TrueHD Atmos and DTS:X play as spatial audio. Other DTS and TrueHD tracks play as multichannel PCM. Turn off if you have no sound.',
			'settings.audioPassthroughOverriddenByNormalization' => 'Off while loudness normalization is on',
			'settings.audioChannelLimit' => 'Audio Channels',
			'settings.audioChannelLimitDescription' => 'Mix decoded audio down for speakers, headphones, or HDMI setups that cannot play every channel',
			'settings.audioChannelLimitOriginal' => 'Original',
			'settings.audioChannelLimitOriginalDescription' => 'Play every channel in the track',
			'settings.audioChannelLimitSurround51' => 'Up to 5.1',
			'settings.audioChannelLimitSurround51Description' => 'Mix 7.1 down to 5.1 for TVs and receivers that only take 5.1 PCM. Passthrough is unaffected.',
			'settings.audioChannelLimitStereo' => 'Stereo',
			'settings.audioChannelLimitStereoDescription' => 'Mix down to two channels for stereo speakers or headphones. Turns passthrough off.',
			'settings.downmixCenterBoost' => 'Center Channel Boost',
			'settings.downmixCenterBoostValue' => ({required Object db}) => '${db} dB',
			'settings.downmixCenterBoostLabel' => 'Boost (dB)',
			'settings.downmixCenterBoostShort' => 'dB',
			'settings.audioDownmixNormalize' => 'Normalize Volume on Downmix',
			'settings.audioDownmixNormalizeDescription' => 'Lower the mix to prevent clipping. Turn off to keep the original volume (may distort loud scenes).',
			'settings.dvConversionMode' => 'Dolby Vision Conversion',
			'settings.dvConversionModeDescription' => 'Choose how Dolby Vision Profile 7 files are handled.',
			'settings.dvConversionAuto' => 'Auto',
			'settings.dvConversionNative' => 'Native / Disabled',
			'settings.dvConversionDv81' => 'P7 → P8.1',
			'settings.dvConversionHevcStrip' => 'P7 → HEVC',
			'settings.dvConversionAutoDescription' => 'Use device capability detection and normal fallback behavior',
			'settings.dvConversionNativeDescription' => 'Force native DV7 and suppress DV conversion retry',
			'settings.dvConversionDv81Description' => 'Force inline RPU conversion to Dolby Vision profile 8.1',
			'settings.dvConversionHevcStripDescription' => 'Strip Dolby Vision RPU/EL layers and present plain HEVC',
			'settings.disableDolbyVision' => 'Disable Dolby Vision',
			'settings.disableDolbyVisionDescription' => 'Play the file\'s HDR10 or HLG layer instead of Dolby Vision, when it has one',
			'settings.hdrSdrConversion' => 'HDR to SDR Conversion',
			'settings.hdrSdrConversionDescription' => 'Choose what converts HDR video when the display can\'t show HDR.',
			'settings.hdrSdrConversionAuto' => 'Auto',
			'settings.hdrSdrConversionAutoDescription' => 'Device on Android 9 and later, player on older versions',
			'settings.hdrSdrConversionDevice' => 'Device',
			'settings.hdrSdrConversionDeviceDescription' => 'Your device\'s video hardware converts it. Fastest, but colors depend on the device',
			'settings.hdrSdrConversionPlayer' => 'Player',
			'settings.hdrSdrConversionPlayerDescription' => 'The player converts it. Consistent colors, but 4K may stutter on low-end TV boxes',
			'settings.deinterlace' => 'Deinterlacing',
			_ => null,
		} ?? switch (path) {
			'settings.deinterlaceDescription' => 'Remove combing artifacts from interlaced video (mpv player only)',
			'settings.deinterlaceOff' => 'Off',
			'settings.deinterlaceOffDescription' => 'Show interlaced video as it is decoded',
			'settings.deinterlaceVideo' => 'Video',
			'settings.deinterlaceVideoDescription' => 'Turn each field into a full frame. For video shot for TV, like sports, news, and concerts',
			'settings.deinterlaceFilm' => 'Film',
			'settings.deinterlaceFilmDescription' => 'Restore the original frames of film and animation telecined to 29.97 fps, common on NTSC DVDs. Video shot for TV stutters. Live TV uses Video',
			'settings.requireProfileSelectionOnOpen' => 'Ask for profile on app open',
			'settings.requireProfileSelectionOnOpenDescription' => 'Show profile selection every time the app is opened',
			'settings.forceTvMode' => 'Force TV mode',
			'settings.forceTvModeDescription' => 'Force TV layout. For devices that don\'t auto-detect. Requires restart.',
			'settings.startInFullscreen' => 'Start in fullscreen',
			'settings.startInFullscreenDescription' => 'Open PlenTV in fullscreen mode at launch',
			'settings.exitFullscreenOnPlayerClose' => 'Exit fullscreen on player close',
			'settings.exitFullscreenOnPlayerCloseDescription' => 'Automatically exit fullscreen when closing the video player',
			'settings.autoHidePerformanceOverlay' => 'Auto-Hide Performance Overlay',
			'settings.autoHidePerformanceOverlayDescription' => 'Fade the performance overlay with the playback controls',
			'settings.show3dButtonDebug' => 'Always show the 3D button',
			'settings.show3dButtonDebugDescription' => 'Show the 3D button on every video, on any device, even when no 3D file was detected. A debug switch — it does not turn on 3D by itself.',
			'settings.cableBoxGuideBeta' => 'Cable box guide (beta)',
			'settings.cableBoxGuideBetaDescription' => 'Switch the Live TV tab to a cable-box style guide, with channel groups, a preview window and programme details on one screen. TV, tablet and Quest only — the phone keeps the usual guide. Turn it off to go back.',
			'settings.cableBoxGuideGroup' => 'Cable box guide',
			'settings.tivimateImport' => 'Import favourites from TiviMate',
			'settings.tivimateImportDescription' => 'Import your TiviMate favourites from a .tmb backup file into one of your connections. Live TV only — movies and series are not imported.',
			'settings.tivimateImportPickFile' => 'Choose backup file',
			'settings.tivimateImportPickHint' => 'Pick a TiviMate .tmb backup file (Premium backup). The file contains your provider login — it is read on this device only and never uploaded.',
			'settings.tivimateImportReading' => 'Reading backup…',
			'settings.tivimateImportPickFailed' => 'Couldn\'t open that file.',
			'settings.tivimateImportReadFailed' => 'PlenTV couldn\'t read that file from where it sits. Move it to the Downloads folder and pick it again.',
			'settings.tivimateImportFailed' => 'The import failed. Nothing was changed.',
			'settings.tivimateImportSources' => 'Sources in this backup',
			'settings.tivimateImportNoSources' => 'No sources found in this backup.',
			'settings.tivimateImportDisabled' => 'Disabled in TiviMate',
			'settings.tivimateImportMatched' => ({required Object name}) => 'Matched: ${name}',
			'settings.tivimateImportNoMatch' => 'No matching connection',
			'settings.tivimateImportTarget' => 'Import into',
			'settings.tivimateImportNoConnections' => 'Add an Xtream or M3U connection first — there is nowhere to import into.',
			'settings.tivimateImportReplace' => 'Replace existing favourites',
			'settings.tivimateImportReplaceDescription' => 'Off: add to your existing favourites. On: replace them with the imported ones.',
			'settings.tivimateImportButton' => 'Import favourites',
			'settings.tivimateImporting' => 'Importing…',
			'settings.tivimateImportNoFavourites' => 'This source has no favourite channels.',
			'settings.tivimateImportDoneTitle' => 'Import done',
			'settings.tivimateImportDone' => ({required Object imported, required Object source, required Object target}) => 'Imported ${imported} favourites from ${source} into ${target}.',
			'settings.tivimateImportAlreadyPresent' => ({required Object count}) => '${count} were already favourites.',
			'settings.tivimateImportSkipped' => ({required Object count}) => '${count} skipped:',
			'settings.tivimateImportSkippedAmbiguous' => ({required Object count}) => 'name matched ${count} channels',
			'settings.tivimateImportSkippedNotFound' => 'no match in this connection',
			'settings.tivimateImportPickBackupTitle' => 'Choose a backup file',
			'settings.tivimateImportPickBackupEmpty' => 'No backup files found in Downloads or on attached storage.',
			'settings.tivimateImportPickBackupRefresh' => 'Refresh',
			'settings.tivimateImportPickBackupAllowAccess' => 'Allow access to files',
			'settings.tivimateImportPickBackupAllowAccessDescription' => 'PlenTV needs access to your files to list your TiviMate backups. Open settings and turn on "Allow access to all files", then come back here.',
			'settings.tivimateImportPickBackupAllowAccessFailed' => 'Couldn\'t open the settings page — open TV Settings, go to Apps, choose PlenTV, and turn on "Allow access to all files".',
			'settings.tivimateImportPickBackupAllowAccessFailedLegacy' => 'Couldn\'t open the settings page — on the Fire TV Stick, go to Settings, then Applications, then Manage Installed Applications, choose PlenTV, then Permissions, and turn on Storage.',
			'settings.guideSize' => 'Guide size',
			'settings.guideSizeCompact' => 'Compact',
			'settings.guideSizeStandard' => 'Standard',
			'settings.guideSizeLarge' => 'Large',
			'settings.panelWindowMemory' => 'Remember panel size',
			'settings.panelWindowMemoryDescription' => 'On a Quest headset, reopen the panel at the size you left it instead of the default size. Turn it off to always start at the default size.',
			'settings.showNavBarLabels' => 'Show Navigation Bar Labels',
			'settings.showNavBarLabelsDescription' => 'Display text labels under navigation bar icons',
			'settings.startupSection' => 'Startup Section',
			'settings.showExploreTab' => 'Show Explore Tab',
			'settings.showExploreTabDescription' => 'Display the Explore tab with content from Plex Discover and connected trackers',
			'settings.liveTvDefaultTab' => 'Default tab',
			'settings.general' => 'General',
			'settings.generalDescription' => 'Language, startup, and window behavior',
			'settings.languageAndRegion' => 'Language & Region',
			'settings.startup' => 'Startup',
			'settings.display' => 'Display',
			'settings.libraryAndCards' => 'Library & Cards',
			'settings.homeScreen' => 'Home Screen',
			'settings.navigation' => 'Navigation',
			'settings.window' => 'Window',
			'settings.player' => 'Player',
			'settings.videoAndDisplay' => 'Video & Display',
			'settings.audio' => 'Audio',
			'settings.quality' => 'Quality',
			'settings.subtitles' => 'Subtitles',
			'settings.seekAndTiming' => 'Seek & Timing',
			'settings.behavior' => 'Behavior',
			'settings.gestures' => 'Gestures',
			'settings.gestureBrightnessSwipe' => 'Brightness Swipe',
			'settings.gestureBrightnessSwipeDescription' => 'Swipe up or down on the left edge to adjust brightness',
			'settings.gestureVolumeSwipe' => 'Volume Swipe',
			'settings.gestureVolumeSwipeDescription' => 'Swipe up or down on the right edge to adjust volume',
			'settings.gesturePinchToZoom' => 'Pinch to Zoom',
			'settings.gesturePinchToZoomDescription' => 'Pinch on the video to zoom in or out',
			'settings.rememberBrightnessLevel' => 'Remember Brightness Level',
			'settings.rememberBrightnessLevelDescription' => 'Start playback at the brightness set by the last swipe',
			'settings.controls' => 'Controls',
			'settings.rememberPlayerChanges' => 'Remember Player Changes',
			'settings.rememberPlayerChangesDescription' => 'Where a change made during playback is saved and reapplied from',
			'settings.scopePlaybackSpeed' => 'Playback Speed',
			'settings.scopeShaderPreset' => 'Shader Preset',
			'settings.scopeAspectRatio' => 'Aspect Ratio',
			'settings.scopeSyncOffsets' => 'Audio & Subtitle Sync',
			'settings.playerScopeOff' => 'Don\'t save',
			'settings.playerScopeGlobal' => 'Everywhere',
			'settings.playerScopeLibrary' => 'Per library',
			'settings.playerScopeTitle' => 'Per show or movie',
			'settings.exportDialogTitle' => 'Export PlenTV settings',
			'settings.scopeZoom' => 'Zoom',
			'settings.guideOpenPosition' => 'Where the guide opens',
			'settings.guideOpenChannel1' => 'First channel',
			'settings.guideOpenResume' => 'Where I left off',
			'settings.guideShowEpisodeLine' => 'Show episode name in programme cells',
			'settings.guideShowEpisodeLineDescription' => 'Under each programme title, show the episode name or number (for example S1E2) instead of the description. Programmes with no episode name or number show no second line.',
			'settings.miniPlayerEngine' => 'Mini-player engine',
			'settings.miniPlayerEngineExoPlayerSurface' => 'ExoPlayer (SurfaceView)',
			'settings.miniPlayerEngineExoPlayerTexture' => 'ExoPlayer (Flutter Texture)',
			'settings.miniPlayerEngineExoPlayerTextureView' => 'ExoPlayer (TextureView)',
			'settings.miniPlayerEngineFvp' => 'fvp (libmdk)',
			'settings.miniPlayerEngineVlc' => 'libVLC',
			'settings.miniPlayerEngineGsy' => 'GSY (IJK kernel)',
			'themeEditor.builtIn' => 'Built-in',
			'themeEditor.presets' => 'Presets',
			'themeEditor.custom' => 'Custom',
			'themeEditor.customEmpty' => 'Not created yet',
			'themeEditor.editCustom' => 'Edit custom theme',
			'themeEditor.editCustomDescription' => 'Choose every color yourself',
			'themeEditor.locked' => 'Unlock with Supporter',
			'themeEditor.savedLocked' => 'Saved — unlocks with Supporter',
			'themeEditor.title' => 'Custom Theme',
			'themeEditor.startFrom' => 'Start from',
			'themeEditor.startFromDescription' => 'Copy all colors from another theme',
			'themeEditor.colors' => 'Colors',
			'themeEditor.preview' => 'Preview',
			'themeEditor.slots.bg' => 'Background',
			'themeEditor.slots.surface' => 'Surface',
			'themeEditor.slots.outline' => 'Outline',
			'themeEditor.slots.text' => 'Text',
			'themeEditor.slots.textMuted' => 'Secondary text',
			'themeEditor.slots.accent' => 'Accent',
			'themeEditor.opacity' => 'Opacity',
			'themeEditor.hexHint' => '#RRGGBB or #AARRGGBB',
			'themeEditor.fromOtherThemes' => 'From other themes',
			'themeEditor.swatchLabel' => ({required Object theme, required Object color}) => '${theme} ${color}',
			'themeEditor.contrast.textOnBg' => 'Text on background',
			'themeEditor.contrast.textOnSurface' => 'Text on surface',
			'themeEditor.contrast.textMutedOnBg' => 'Secondary text on background',
			'themeEditor.contrast.textMutedOnSurface' => 'Secondary text on surface',
			'themeEditor.contrast.accentOnBg' => 'Accent on background',
			'themeEditor.contrast.accentOnSurface' => 'Accent on surface',
			'themeEditor.contrast.labelOnAccent' => 'Button label on accent',
			'themeEditor.lowContrast' => ({required Object pair, required Object ratio, required Object minimum}) => '${pair}: ${ratio}:1, below the recommended ${minimum}:1',
			'themeEditor.discardTitle' => 'Discard changes?',
			'themeEditor.discardMessage' => 'Your unsaved color changes will be lost.',
			'themeEditor.discard' => 'Discard',
			'themeEditor.previewCardTitle' => ({required Object number}) => 'Episode ${number}',
			'themeEditor.previewCardSubtitle' => ({required Object minutes}) => '${minutes} min left',
			'themeEditor.previewSwitch' => 'Autoplay',
			'themeEditor.previewMutedText' => 'Secondary text reads like this',
			'search.hint' => 'Search movies, shows, music...',
			'search.tryDifferentTerm' => 'Try a different search term',
			'search.searchYourMedia' => 'Search your media',
			'search.enterTitleActorOrKeyword' => 'Enter a title, actor, or keyword',
			'search.people' => 'People',
			'search.allLibraries' => 'All libraries',
			'search.noResultsInLibrary' => ({required Object library}) => 'No results in ${library}',
			'search.hiddenByCategoryFilter' => ({required num n, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 matching title is in a category you turned off', other: '${count} matching titles are in categories you turned off', ), 
			'search.hiddenByCategoryFilterGroup' => ({required num n, required Object group, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 matching title is in the ${group} group, which you turned off', other: '${count} matching titles are in the ${group} group, which you turned off', ), 
			'search.hiddenByCategoryFilterGroups' => ({required num n, required Object groups, required Object count}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 matching title is in the ${groups} groups, which you turned off', other: '${count} matching titles are in the ${groups} groups, which you turned off', ), 
			'hotkeys.setShortcutFor' => ({required Object actionName}) => 'Set Shortcut for ${actionName}',
			'hotkeys.clearShortcut' => 'Clear shortcut',
			'hotkeys.noShortcutSet' => 'No shortcut set',
			'hotkeys.currentShortcut' => 'Current shortcut:',
			'hotkeys.pressToRecord' => 'Select to record a shortcut',
			'hotkeys.recordingShortcut' => 'Press the shortcut now',
			'hotkeys.actions.playPause' => 'Play/Pause',
			'hotkeys.actions.volumeUp' => 'Volume Up',
			'hotkeys.actions.volumeDown' => 'Volume Down',
			'hotkeys.actions.seekForward' => ({required Object seconds}) => 'Seek Forward (${seconds}s)',
			'hotkeys.actions.seekBackward' => ({required Object seconds}) => 'Seek Backward (${seconds}s)',
			'hotkeys.actions.fullscreenToggle' => 'Toggle Fullscreen',
			'hotkeys.actions.muteToggle' => 'Toggle Mute',
			'hotkeys.actions.subtitleToggle' => 'Toggle Subtitles',
			'hotkeys.actions.audioTrackNext' => 'Next Audio Track',
			'hotkeys.actions.subtitleTrackNext' => 'Next Subtitle Track',
			'hotkeys.actions.chapterNext' => 'Next Chapter',
			'hotkeys.actions.chapterPrevious' => 'Previous Chapter',
			'hotkeys.actions.episodeNext' => 'Next Episode',
			'hotkeys.actions.episodePrevious' => 'Previous Episode',
			'hotkeys.actions.speedIncrease' => 'Increase Speed',
			'hotkeys.actions.speedDecrease' => 'Decrease Speed',
			'hotkeys.actions.speedReset' => 'Reset Speed',
			'hotkeys.actions.zoomIn' => 'Zoom In',
			'hotkeys.actions.zoomOut' => 'Zoom Out',
			'hotkeys.actions.zoomReset' => 'Reset Zoom',
			'hotkeys.actions.subSeekNext' => 'Seek to Next Subtitle',
			'hotkeys.actions.subSeekPrev' => 'Seek to Previous Subtitle',
			'hotkeys.actions.shaderToggle' => 'Toggle Shaders',
			'hotkeys.actions.skipMarker' => 'Skip Intro/Credits',
			'hotkeys.actions.screenshot' => 'Take Screenshot',
			'fileInfo.title' => 'File Info',
			'fileInfo.overview' => 'Overview',
			'fileInfo.video' => 'Video',
			'fileInfo.audio' => 'Audio',
			'fileInfo.subtitles' => 'Subtitles',
			'fileInfo.images' => 'Embedded Images',
			'fileInfo.dataStreams' => 'Data Streams',
			'fileInfo.lyrics' => 'Lyrics',
			'fileInfo.file' => 'File',
			'fileInfo.attachments' => 'Attachments',
			'fileInfo.delivery' => 'Delivery',
			'fileInfo.versionCounter' => ({required Object index, required Object count}) => 'Version ${index} of ${count}',
			'fileInfo.fileCounter' => ({required Object index, required Object count}) => 'File ${index} of ${count}',
			'fileInfo.noStreams' => 'The server reported no streams for this file.',
			'fileInfo.copyPath' => 'Copy path',
			'fileInfo.pathCopied' => 'File path copied',
			'fileInfo.codec' => 'Codec',
			'fileInfo.codecTag' => 'Codec Tag',
			'fileInfo.resolution' => 'Resolution',
			'fileInfo.codedResolution' => 'Coded Resolution',
			'fileInfo.bitrate' => 'Bitrate',
			'fileInfo.frameRate' => 'Frame Rate',
			'fileInfo.rotation' => 'Rotation',
			'fileInfo.comment' => 'Comment',
			'fileInfo.audioDescription' => 'Audio Description',
			'fileInfo.headerCompression' => 'Header Compression',
			'fileInfo.sidecarFile' => 'Sidecar File',
			'fileInfo.transportTimestamp' => 'Transport Timestamp',
			'fileInfo.displayOffset' => 'Display Offset',
			'fileInfo.previewFailureCode' => 'Preview Failure Code',
			'fileInfo.previewRetries' => 'Preview Retries',
			'fileInfo.aspectRatio' => 'Aspect Ratio',
			'fileInfo.pixelAspectRatio' => 'Pixel Aspect Ratio',
			'fileInfo.profile' => 'Profile',
			'fileInfo.level' => 'Level',
			'fileInfo.bitDepth' => 'Bit Depth',
			'fileInfo.pixelFormat' => 'Pixel Format',
			'fileInfo.colorSpace' => 'Color Space',
			'fileInfo.colorRange' => 'Color Range',
			'fileInfo.colorPrimaries' => 'Color Primaries',
			'fileInfo.colorTransfer' => 'Color Transfer',
			'fileInfo.chromaSubsampling' => 'Chroma Subsampling',
			'fileInfo.chromaLocation' => 'Chroma Location',
			'fileInfo.scanType' => 'Scan Type',
			'fileInfo.interlaced' => 'Interlaced',
			'fileInfo.anamorphic' => 'Anamorphic',
			'fileInfo.referenceFrames' => 'Reference Frames',
			'fileInfo.dynamicRange' => 'Dynamic Range',
			'fileInfo.dolbyVision' => 'Dolby Vision',
			'fileInfo.dolbyVisionLevel' => 'Dolby Vision Level',
			'fileInfo.dolbyVisionVersion' => 'Dolby Vision Version',
			'fileInfo.dolbyVisionLayers' => 'Dolby Vision Layers',
			'fileInfo.baseLayerCompatibility' => 'Base Layer Compatibility',
			'fileInfo.avcBitstream' => 'AVC Bitstream',
			'fileInfo.nalLengthSize' => 'NAL Length Size',
			'fileInfo.scalingMatrix' => 'Custom Scaling Matrix',
			'fileInfo.streamIdentifier' => 'Stream Identifier',
			'fileInfo.streamIndex' => 'Stream Index',
			'fileInfo.streamId' => 'Stream ID',
			'fileInfo.language' => 'Language',
			'fileInfo.languageCode' => 'Language Code',
			'fileInfo.streamTitle' => 'Track Title',
			'fileInfo.channels' => 'Channels',
			'fileInfo.sampleRate' => 'Sample Rate',
			'fileInfo.spatialAudio' => 'Spatial Audio',
			'fileInfo.textBased' => 'Text Based',
			'fileInfo.subtitleFormat' => 'Sidecar Format',
			'fileInfo.provider' => 'Provider',
			'fileInfo.matchScore' => 'Match Score',
			'fileInfo.externalDelivery' => 'Can Be Served Separately',
			'fileInfo.sidecarPath' => 'Sidecar Path',
			'fileInfo.sourceStream' => 'Copied From',
			'fileInfo.temporary' => 'Temporary',
			'fileInfo.timeBase' => 'Time Base',
			'fileInfo.overallBitrate' => 'Overall Bitrate',
			'fileInfo.path' => 'Path',
			'fileInfo.fileName' => 'File Name',
			'fileInfo.size' => 'Size',
			'fileInfo.totalSize' => 'Total Size',
			'fileInfo.container' => 'Container',
			'fileInfo.duration' => 'Duration',
			'fileInfo.previewThumbnails' => 'Preview Thumbnails',
			'fileInfo.previewIndex' => 'Preview Index',
			'fileInfo.packetLength' => 'Packet Length',
			'fileInfo.filePresent' => 'File Present',
			'fileInfo.fileReadable' => 'Readable by Server',
			'fileInfo.streamPath' => 'Stream Path',
			'fileInfo.optimizedForStreaming' => 'Optimized for Streaming',
			'fileInfo.has64bitOffsets' => '64-bit Offsets',
			'fileInfo.protocol' => 'Protocol',
			'fileInfo.mediaType' => 'Media Type',
			'fileInfo.sourceKind' => 'Source Kind',
			'fileInfo.optimizedVersion' => 'Optimized Version',
			'fileInfo.optimizationTarget' => 'Optimization Target',
			'fileInfo.deletedAt' => 'Deleted',
			'fileInfo.remoteSource' => 'Remote Source',
			'fileInfo.infiniteStream' => 'Infinite Stream',
			'fileInfo.directPlay' => 'Direct Play',
			'fileInfo.directStream' => 'Direct Stream',
			'fileInfo.transcoding' => 'Transcoding',
			'fileInfo.etag' => 'ETag',
			'fileInfo.versionId' => 'Version ID',
			'fileInfo.fileId' => 'File ID',
			'fileInfo.defaultAudioTrack' => 'Default Audio Track',
			'fileInfo.defaultSubtitleTrack' => 'Default Subtitle Track',
			'fileInfo.subtitlesOff' => 'Off',
			'fileInfo.flagDefault' => 'Default',
			'fileInfo.flagForced' => 'Forced',
			'fileInfo.flagSelected' => 'Selected',
			'fileInfo.flagExternal' => 'External',
			'fileInfo.flagHearingImpaired' => 'Hearing impaired',
			'fileInfo.flagDub' => 'Dub',
			'fileInfo.flagOriginal' => 'Original',
			'fileInfo.channelsMono' => 'Mono',
			'fileInfo.dolbyVisionProfile' => ({required Object profile}) => 'Profile ${profile}',
			'mediaMenu.markAsWatched' => 'Mark as Watched',
			'mediaMenu.markAsUnwatched' => 'Mark as Unwatched',
			'mediaMenu.removeFromContinueWatching' => 'Remove from Continue Watching',
			'mediaMenu.viewDetails' => 'View details',
			'mediaMenu.goToSeries' => 'Go to series',
			'mediaMenu.shufflePlay' => 'Shuffle Play',
			'mediaMenu.shuffleNotAvailableOffline' => 'Shuffle not available offline',
			'mediaMenu.fileInfo' => 'File Info',
			'mediaMenu.iptvCategoryUnknown' => 'Category unknown',
			'mediaMenu.iptvCategoryUnknownDetail' => 'This item has no provider category, so there is nothing to turn off.',
			'mediaMenu.hideIptvCategoryTitle' => 'Hide this category?',
			'mediaMenu.hideIptvCategoryMessage' => ({required Object name}) => 'Movies and series in ${name} will be hidden. You can turn this category back on in IPTV settings.',
			'mediaMenu.iptvCategoryHidden' => ({required Object name}) => 'Category ${name} hidden',
			'mediaMenu.deleteEpisodeFromServer' => 'Delete episode from server',
			'mediaMenu.deleteSeasonFromServer' => 'Delete season from server',
			'mediaMenu.deleteShowFromServer' => 'Delete show from server',
			'mediaMenu.deleteMovieFromServer' => 'Delete movie from server',
			'mediaMenu.deleteEpisodeTitle' => 'Delete this episode?',
			'mediaMenu.deleteSeasonTitle' => 'Delete this season?',
			'mediaMenu.deleteShowTitle' => 'Delete this show?',
			'mediaMenu.deleteMovieTitle' => 'Delete this movie?',
			'mediaMenu.deleteEpisodeConfirm' => 'Delete episode',
			'mediaMenu.deleteSeasonConfirm' => 'Delete season',
			'mediaMenu.deleteShowConfirm' => 'Delete show',
			'mediaMenu.deleteMovieConfirm' => 'Delete movie',
			'mediaMenu.deleteAnyway' => 'Delete anyway',
			'mediaMenu.confirmDeleteTarget' => ({required Object title}) => 'Permanently delete ${title} from your server?',
			'mediaMenu.deleteMultipleWarning' => 'This includes all episodes and their files.',
			'mediaMenu.deleteEpisodeCountWarning' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'This deletes all ${n} episode in it, and its file.', other: 'This deletes all ${n} episodes in it, and their files.', ), 
			'mediaMenu.deleteMultiPartWarning' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'This item is stored as ${n} file, which will be deleted.', other: 'This item is stored across ${n} files, and all of them will be deleted.', ), 
			'mediaMenu.deleteSharedFileHeading' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} other episode is stored in the same file and will be deleted too:', other: '${n} other episodes are stored in the same file and will be deleted too:', ), 
			'mediaMenu.deleteScopeUnverifiedProbeFailed' => 'PlenTV could not check which files this will remove, so it may delete more than the item named above. Cancel and try again, or delete anyway.',
			'mediaMenu.deleteScopeUnverifiedNoFileInfo' => 'Your server did not provide file details for this item, so PlenTV cannot check which files this will remove. It may delete more than the item named above.',
			'mediaMenu.mediaDeletedSuccessfully' => 'Media item deleted successfully',
			'mediaMenu.mediaFailedToDelete' => 'Failed to delete media item',
			'mediaMenu.rate' => 'Rate',
			'mediaMenu.playFromBeginning' => 'Play from Beginning',
			'mediaMenu.playVersion' => 'Play Version...',
			'mediaMenu.addToFavorites' => 'Add to favourites',
			'mediaMenu.removeFromFavorites' => 'Remove from favourites',
			'rateSheet.title' => 'Rate',
			'rateSheet.server' => 'Server',
			'rateSheet.favorite' => 'Favorite',
			'rateSheet.favorited' => 'Favorited',
			'rateSheet.saved' => 'Saved',
			'rateSheet.notAvailable' => 'No match found',
			'rateSheet.noConnectedServices' => 'Connect a service in Settings to rate there.',
			'accessibility.mediaCardMovie' => ({required Object title}) => '${title}, movie',
			'accessibility.mediaCardShow' => ({required Object title}) => '${title}, TV show',
			'accessibility.mediaCardEpisode' => ({required Object title, required Object episodeInfo}) => '${title}, ${episodeInfo}',
			'accessibility.mediaCardSeason' => ({required Object title, required Object seasonInfo}) => '${title}, ${seasonInfo}',
			'accessibility.mediaCardWatched' => 'watched',
			'accessibility.mediaCardPartiallyWatched' => ({required Object percent}) => '${percent} percent watched',
			'accessibility.mediaCardUnwatched' => 'unwatched',
			'accessibility.tapToPlay' => 'Tap to play',
			'accessibility.decrease' => 'Decrease',
			'accessibility.increase' => 'Increase',
			'accessibility.decreaseValue' => ({required Object label}) => 'Decrease ${label}',
			'accessibility.increaseValue' => ({required Object label}) => 'Increase ${label}',
			'accessibility.hue' => 'Hue',
			'accessibility.saturation' => 'Saturation',
			'accessibility.brightness' => 'Brightness',
			'accessibility.hexColor' => 'Hex color',
			'accessibility.expandText' => 'Expand text',
			'accessibility.collapseText' => 'Collapse text',
			'accessibility.alphabetNavigation' => 'Alphabet navigation',
			'accessibility.alphabetScrollHint' => 'Swipe up or down to move by letter',
			'accessibility.rowColumnPosition' => ({required Object row, required Object rowCount, required Object column, required Object columnCount}) => 'Row ${row} of ${rowCount}, column ${column} of ${columnCount}',
			'accessibility.rowPosition' => ({required Object row, required Object rowCount}) => 'Row ${row} of ${rowCount}',
			'accessibility.autoScrollPlay' => 'Play auto-scroll',
			'accessibility.autoScrollPause' => 'Pause auto-scroll',
			'accessibility.hueShort' => 'H',
			'accessibility.saturationShort' => 'S',
			'accessibility.valueShort' => 'V',
			'tooltips.shufflePlay' => 'Shuffle play',
			'tooltips.playTrailer' => 'Play trailer',
			'tooltips.markAsWatched' => 'Mark as watched',
			'tooltips.markAsUnwatched' => 'Mark as unwatched',
			'audioTracks.track' => ({required Object n}) => 'Audio Track ${n}',
			'videoControls.audioLabel' => 'Audio',
			'videoControls.subtitlesLabel' => 'Subtitles',
			'videoControls.addTime' => ({required Object amount, required Object unit}) => '+${amount}${unit}',
			'videoControls.letterbox' => 'Letterbox',
			'videoControls.fillScreen' => 'Fill screen',
			'videoControls.stretch' => 'Stretch',
			'videoControls.lockRotation' => 'Lock rotation',
			'videoControls.unlockRotation' => 'Unlock rotation',
			'videoControls.timerActive' => 'Timer Active',
			'videoControls.playbackWillPauseIn' => ({required Object duration}) => 'Playback will pause in ${duration}',
			'videoControls.sleepTimerEndOfVideo' => 'End of current video',
			'videoControls.sleepTimerStopAtHeader' => 'Stop at',
			'videoControls.sleepTimerDurationHeader' => 'Timer',
			'videoControls.playbackWillPauseAtEnd' => 'Playback will pause at the end of this video',
			'videoControls.stillWatching' => 'Still watching?',
			'videoControls.pausingIn' => ({required Object seconds}) => 'Pausing in ${seconds}s',
			'videoControls.continueWatching' => 'Continue',
			'videoControls.autoPlayNext' => 'Auto-Play Next',
			'videoControls.playNext' => 'Play Next',
			'videoControls.playButton' => 'Play',
			'videoControls.pauseButton' => 'Pause',
			'videoControls.playbackPaused' => 'Paused',
			'videoControls.playbackResumed' => 'Playing',
			'videoControls.streamStalled' => 'Stream stalled',
			'videoControls.liveReconnecting' => 'Reconnecting…',
			'videoControls.loadingVideo' => 'Loading video',
			'videoControls.showPlaybackControls' => 'Show playback controls',
			'videoControls.hidePlaybackControls' => 'Hide playback controls',
			'videoControls.seekBackwardButton' => ({required Object seconds}) => 'Seek backward ${seconds} seconds',
			'videoControls.seekForwardButton' => ({required Object seconds}) => 'Seek forward ${seconds} seconds',
			'videoControls.previousButton' => 'Previous episode',
			'videoControls.nextButton' => 'Next episode',
			'videoControls.previousChapterButton' => 'Previous chapter',
			'videoControls.nextChapterButton' => 'Next chapter',
			'videoControls.muteButton' => 'Mute',
			'videoControls.unmuteButton' => 'Unmute',
			'videoControls.settingsButton' => 'Playback Settings',
			'videoControls.tracksButton' => 'Audio & Subtitles',
			'videoControls.chaptersButton' => 'Chapters',
			'videoControls.versionQualityButton' => 'Version & Quality',
			'videoControls.versionColumnHeader' => 'Version',
			'videoControls.qualityColumnHeader' => 'Quality',
			'videoControls.qualityOriginal' => 'Original',
			'videoControls.qualityPresetLabel' => ({required Object resolution, required Object bitrate}) => '${resolution}p ${bitrate} Mbps',
			'videoControls.transcodeUnavailableFallback' => 'Transcoding unavailable — playing original quality',
			'videoControls.subtitleUnavailableFallback' => 'Selected subtitles could not be loaded — continuing without subtitles',
			'videoControls.pipButton' => 'Picture-in-Picture mode',
			'videoControls.aspectRatioButton' => 'Aspect ratio',
			'videoControls.ambientLighting' => 'Ambient lighting',
			'videoControls.fullscreenButton' => 'Enter fullscreen',
			'videoControls.exitFullscreenButton' => 'Exit fullscreen',
			'videoControls.alwaysOnTopButton' => 'Always on top',
			'videoControls.rotationLockButton' => 'Rotation lock',
			'videoControls.lockScreen' => 'Lock screen',
			'videoControls.screenLockButton' => 'Screen lock',
			'videoControls.timelineSlider' => 'Video timeline',
			'videoControls.volumeSlider' => 'Volume level',
			'videoControls.endsAt' => ({required Object time}) => 'Ends at ${time}',
			'videoControls.pipActive' => 'Playing in Picture-in-Picture',
			'videoControls.pipFailed' => 'Picture-in-picture failed to start',
			'videoControls.screenshotSaved' => 'Screenshot saved',
			'videoControls.screenshotFailed' => 'Couldn\'t take a screenshot',
			'videoControls.zoomPercent' => ({required Object percent}) => 'Zoom ${percent}%',
			'videoControls.volumePercent' => ({required Object percent}) => 'Volume ${percent}%',
			'videoControls.pipErrors.androidVersion' => 'Requires Android 8.0 or newer',
			'videoControls.pipErrors.iosVersion' => 'Requires iOS 15.0 or newer',
			'videoControls.pipErrors.permissionDisabled' => 'Picture-in-picture is disabled. Enable it in system settings.',
			'videoControls.pipErrors.notSupported' => 'Device doesn\'t support picture-in-picture mode',
			'videoControls.pipErrors.voSwitchFailed' => 'Failed to switch video output for picture-in-picture',
			'videoControls.pipErrors.failed' => 'Picture-in-picture failed to start',
			'videoControls.pipErrors.prepareFailed' => 'Picture-in-picture could not be prepared',
			'videoControls.pipErrors.unknown' => ({required Object error}) => 'An error occurred: ${error}',
			'videoControls.chapters' => 'Chapters',
			'videoControls.noChaptersAvailable' => 'No chapters available',
			'videoControls.queue' => 'Queue',
			'videoControls.noQueueItems' => 'No items in queue',
			'videoControls.noAudioDevicesAvailable' => 'No audio devices available',
			'videoControls.searchSubtitles' => 'Search Subtitles',
			'videoControls.language' => 'Language',
			'videoControls.noSubtitlesFound' => 'No subtitles found',
			'videoControls.subtitleDownloaded' => 'Subtitle downloaded',
			'videoControls.subtitleDownloadedNotApplied' => 'Subtitle downloaded, but it could not be selected',
			'videoControls.subtitleDownloadFailed' => 'Failed to download subtitle',
			'videoControls.searchLanguages' => 'Search languages...',
			'videoControls.skipIntro' => 'Skip Intro',
			'videoControls.skipCredits' => 'Skip Credits',
			'videoControls.nextEpisode' => 'Next Episode',
			'videoControls.subtitleTrack' => ({required Object n}) => 'Track ${n}',
			'videoControls.subtitleFile' => ({required Object name}) => 'Subtitle ${name}',
			'videoControls.forcedTrack' => ({required Object label}) => '${label} (Forced)',
			'videoControls.osdSubtitlesOff' => 'Subtitles: Off',
			'videoControls.osdSubtitles' => ({required Object track}) => 'Subtitles: ${track}',
			'videoControls.osdAudio' => ({required Object track}) => 'Audio: ${track}',
			'videoControls.tapToUnlock' => 'Tap to unlock',
			'videoControls.tapAgainToUnlock' => 'Tap again to unlock',
			'videoControls.subtitleDownloadTimedOut' => 'The subtitle didn\'t appear in time. The download may have failed',
			'stereo3d.title' => '3D',
			'stereo3d.button' => '3D',
			'stereo3d.buttonTooltip' => '3D settings',
			'stereo3d.layout' => 'Layout',
			'stereo3d.layout2d' => '2D',
			'stereo3d.layoutSbs' => 'Side by side',
			'stereo3d.layoutOu' => 'Over-under',
			'stereo3d.layoutVr180' => 'VR180',
			'stereo3d.layoutVr360' => 'VR360',
			'stereo3d.layoutAuto' => 'Auto (detect)',
			'stereo3d.packing' => 'Packing',
			'stereo3d.packingHalf' => 'Half',
			'stereo3d.packingFull' => 'Full',
			'stereo3d.swapEyes' => 'Swap eyes',
			'stereo3d.swapEyesDescription' => 'Fix depth that looks inside-out — near things far away.',
			'stereo3d.remember2dForTitle' => 'Remember 2D for this title',
			'stereo3d.remember2dForTitleDescription' => 'Saves 2D (left eye) for this title, for the next time it plays. The picture playing now stays as it is.',
			'stereo3d.watchInVr' => 'Watch in VR',
			'stereo3d.screenSize' => 'Screen size',
			'stereo3d.screenDistance' => 'Screen distance',
			'stereo3d.screenCurvature' => 'Screen curvature',
			'stereo3d.depth' => '3D depth',
			'stereo3d.recenter' => 'Recenter screen',
			'stereo3d.passthroughBrightness' => 'Room brightness',
			'stereo3d.passthroughBrightnessDescription' => 'How bright the real room looks through the headset.',
			'stereo3d.rememberForTitle' => 'Remember for this title',
			_ => null,
		} ?? switch (path) {
			'stereo3d.resetToAutoDetect' => 'Reset to auto-detect',
			'stereo3d.subtitleDepth' => 'Subtitle depth',
			'stereo3d.subtitleDepthBelow' => 'Below screen',
			'stereo3d.subtitleDepthOnScreen' => 'On screen',
			'stereo3d.subtitleDepthFollow' => 'Follow view',
			'stereo3d.screenLock' => 'Screen lock',
			'stereo3d.screenLockWorld' => 'Fixed in the room',
			'stereo3d.screenLockHead' => 'Follows your head',
			'stereo3d.screenPreset' => 'Screen preset',
			'stereo3d.screenPresetTv' => 'TV',
			'stereo3d.screenPresetCinema' => 'Cinema',
			'stereo3d.screenPresetCustom' => 'Custom',
			'stereo3d.refreshRate' => 'Refresh rate',
			'stereo3d.foveatedRendering' => 'Foveated rendering',
			'stereo3d.foveatedRenderingDescription' => 'Render the edges of your view at lower resolution to save battery and heat. Turn it off if the edges look blurry.',
			'stereo3d.dynamicResolution' => 'Dynamic resolution',
			'stereo3d.dynamicResolutionDescription' => 'Lower the render resolution briefly to hold the frame rate.',
			'stereo3d.spatialAudio' => 'Spatial audio',
			'stereo3d.spatialAudioDescription' => 'Sound comes from where the screen is.',
			'stereo3d.handTracking' => 'Hand tracking',
			'stereo3d.handTrackingDescription' => 'Pinch to play or pause, grab the screen to move it.',
			'stereo3d.cooperativeOverlay' => 'Controls over the movie',
			'stereo3d.cooperativeOverlayDescription' => 'Show the controls panel floating over the VR scene instead of leaving VR to change a setting.',
			'stereo3d.autoDim' => 'Dim the room while playing',
			'stereo3d.autoDimDescription' => 'The room darkens while a movie plays so the screen pops; it brightens when the controls open.',
			'stereo3d.playbackSpeed' => 'Playback speed',
			'stereo3d.chapters' => 'Chapters',
			'stereo3d.sleepTimer' => 'Sleep timer',
			'stereo3d.needsHeadset' => 'Needs a headset — these settings only work on a Quest.',
			'stereo3d.externalSubtitles' => 'External subtitles',
			'stereo3d.externalSubtitlesDescription' => 'Load a subtitle file (SRT or ASS) for this video.',
			'stereo3d.vrUnavailable' => 'Couldn\'t start the VR player. Make sure you\'re on a Quest headset.',
			'stereo3d.vrFailedEgl' => 'Couldn\'t start VR: the headset\'s display couldn\'t be opened. Try closing other apps and starting again.',
			'stereo3d.vrFailedOpenxr' => 'Couldn\'t start VR: the headset\'s VR system didn\'t answer. Try restarting the headset.',
			'stereo3d.vrFailedActions' => 'Couldn\'t start VR: the headset\'s controllers couldn\'t be set up.',
			'stereo3d.vrFailedMpv' => 'Couldn\'t start VR: the video couldn\'t be opened in VR. Try playing it in 2D first.',
			'stereo3d.vrFailedGl' => 'Couldn\'t start VR: the headset\'s graphics couldn\'t be set up.',
			'stereo3d.vrFailedLibraryMissing' => 'Couldn\'t start VR: the VR player is missing from this install. Reinstall the app.',
			'stereo3d.vrFailedInvalidRequest' => 'Couldn\'t start VR: the video link was missing.',
			'stereo3d.vrFailedAlreadyRunning' => 'A VR session is already running. Close it before starting another.',
			'stereo3d.vrFailedStart' => 'Couldn\'t start the VR player. Try again.',
			'stereo3d.recentered' => 'View recentred',
			'stereo3d.notInVr' => 'Not watching in VR right now',
			'messages.markedAsWatched' => 'Marked as watched',
			'messages.markedAsUnwatched' => 'Marked as unwatched',
			'messages.markedAsWatchedOffline' => 'Marked as watched (will sync when online)',
			'messages.markedAsUnwatchedOffline' => 'Marked as unwatched (will sync when online)',
			'messages.autoRemovedWatchedDownload' => ({required Object title}) => 'Auto-removed: ${title}',
			'messages.autoRemovedWatchedDownloads' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Auto-removed ${n} watched download', other: 'Auto-removed ${n} watched downloads', ), 
			'messages.removedFromContinueWatching' => 'Removed from Continue Watching',
			'messages.errorLoading' => ({required Object error}) => 'Error: ${error}',
			'messages.searchPartialResults' => 'Some media servers could not be searched. Showing available results.',
			'messages.streamInterrupted' => 'The stream was interrupted. Press play or seek to retry.',
			'messages.liveStreamInterrupted' => 'The live stream was interrupted. Press play to retry.',
			'messages.fileInfoNotAvailable' => 'File information not available',
			'messages.playbackAuthenticationRequired' => 'Sign in to the media server again to play this item.',
			'messages.playbackServerUnavailable' => 'The media server is unavailable. Try again later.',
			'messages.playbackDataInvalid' => 'The server returned invalid playback information.',
			'messages.playbackCancelled' => 'Playback was canceled.',
			'messages.playbackFailed' => 'Playback could not be started.',
			'messages.playbackFailedDetail' => ({required Object error}) => 'Playback could not be started: ${error}',
			'messages.playbackFailedViaTunnel' => 'Playback could not be started. The tunnel was on but the stream did not load — check the tunnel is still connected and try again.',
			'messages.audioOutputFailed' => 'The audio output stopped responding. Check the TV or receiver\'s audio connection; if other apps have no sound either, restart the device.',
			'messages.mediaUnavailable' => 'This content is no longer available.',
			'messages.errorLoadingFileInfo' => ({required Object error}) => 'Error loading file info: ${error}',
			'messages.errorLoadingSeries' => 'Error loading series',
			'messages.musicNotSupported' => 'Music playback is not yet supported',
			'messages.noDescriptionAvailable' => 'No description available',
			'messages.noProfilesAvailable' => 'No profiles available',
			'messages.contactAdminForProfiles' => 'Contact your server administrator to add profiles',
			'messages.unableToDetermineLibrarySection' => 'Unable to determine library section for this item',
			'messages.logsCleared' => 'Logs cleared',
			'messages.logsCopied' => 'Logs copied to clipboard',
			'messages.noLogsAvailable' => 'No logs available',
			'messages.libraryScanning' => ({required Object title}) => 'Scanning "${title}"...',
			'messages.libraryScanStarted' => ({required Object title}) => 'Library scan started for "${title}"',
			'messages.libraryScanFailed' => ({required Object error}) => 'Failed to scan library: ${error}',
			'messages.metadataRefreshing' => ({required Object title}) => 'Refreshing metadata for "${title}"...',
			'messages.metadataRefreshStarted' => ({required Object title}) => 'Metadata refresh started for "${title}"',
			'messages.metadataRefreshFailed' => ({required Object error}) => 'Failed to refresh metadata: ${error}',
			'messages.logoutConfirm' => 'Are you sure you want to log out? This deletes everything in the app: every connection (including IPTV), every profile, and all settings. To sign out of just one Plex account, use the Sign out entry for that account in this menu instead.',
			'messages.noSeasonsFound' => 'No seasons found',
			'messages.seasonsLoadFailed' => 'Couldn\'t load seasons',
			'messages.noEpisodesFound' => 'No episodes found in first season',
			'messages.noEpisodesFoundGeneral' => 'No episodes found',
			'messages.episodesLoadFailed' => 'Couldn\'t load episodes',
			'messages.noResultsFound' => 'No results found',
			'messages.sleepTimerSet' => ({required Object label}) => 'Sleep timer set for ${label}',
			'messages.noItemsAvailable' => 'No items available',
			'messages.failedToCreatePlayQueueNoItems' => 'Failed to create a play queue — no items',
			'messages.failedPlayback' => ({required Object action, required Object error}) => 'Failed to ${action}: ${error}',
			'messages.switchingToCompatiblePlayer' => 'Switching to compatible player...',
			'messages.serverLimitTitle' => 'Playback failed',
			'messages.serverLimitBody' => 'Server error (HTTP 500). A bandwidth/transcoding limit likely rejected this session. Ask the owner to adjust it.',
			'messages.mediaUnreadableTitle' => 'File unavailable',
			'messages.mediaUnreadableBody' => 'The server found this item but could not read its file (HTTP 404). The file was probably moved, deleted, or its storage is offline. Ask the server owner to check the file and rescan the library.',
			'messages.serverBusyTitle' => 'Stream unavailable',
			'messages.serverBusyBody' => 'The server kept refusing to stream this file (HTTP 503). It may be restarting, busy, or the file\'s storage may be offline. Try again in a moment — if it keeps happening, ask the server owner to check the server and the file\'s storage.',
			'messages.playbackNotAllowedTitle' => 'Playback not allowed',
			'messages.playbackNotAllowedBody' => 'The server refused to stream this item (HTTP 403). Your account may not have permission to play it, or the server may only allow playback on its local network.',
			'messages.logsUploaded' => 'Log submitted',
			'messages.logsUploadFailed' => 'Couldn\'t submit the log',
			'messages.debugLogExported' => 'Debug file saved',
			'messages.debugLogExportFailed' => 'Failed to save debug file',
			'messages.burnedSubtitlesUseMenu' => 'Subtitles are burned into this stream. Change them from the subtitle menu.',
			'messages.noVideoUrl' => 'No video URL available',
			'messages.playbackNoMediaSources' => 'The server returned no playable media sources',
			'messages.playbackDataNotPrepared' => 'Playback was started before its data was ready',
			'messages.streamSelectionUnavailable' => 'Stream selection is not available for this source',
			'messages.streamSelectionFailed' => 'Could not apply the selected streams',
			'messages.trackSelectionNotRemembered' => 'This track choice applies to the current playback only.',
			'messages.serverUnavailableForProfile' => 'No server is available for the active profile',
			'messages.autoDumpPathCopied' => 'Auto-dump path copied',
			'messages.autoDumpShareFailed' => 'Could not share the auto-dump',
			'messages.githubIssue' => 'GitHub issue',
			'messages.logSubmitNotConfigured' => 'Log submit isn\'t set up in this build yet.',
			'messages.serverLimitTranscode' => 'Try transcoding',
			'subtitlingStyling.text' => 'Text',
			'subtitlingStyling.border' => 'Border',
			'subtitlingStyling.background' => 'Background',
			'subtitlingStyling.fontSize' => 'Font Size',
			'subtitlingStyling.textColor' => 'Text Color',
			'subtitlingStyling.borderSize' => 'Border Size',
			'subtitlingStyling.borderColor' => 'Border Color',
			'subtitlingStyling.backgroundOpacity' => 'Background Opacity',
			'subtitlingStyling.backgroundColor' => 'Background Color',
			'subtitlingStyling.position' => 'Position',
			'subtitlingStyling.assOverride' => 'ASS Override',
			'subtitlingStyling.overrideScale' => 'Scale',
			'subtitlingStyling.overrideForce' => 'Force',
			'subtitlingStyling.overrideStrip' => 'Remove styling',
			'subtitlingStyling.positionTop' => 'Top',
			'subtitlingStyling.positionBottom' => 'Bottom',
			'subtitlingStyling.useMargins' => 'Use margins',
			'subtitlingStyling.useMarginsDescription' => 'Allow text subtitles in the space outside the video. Styled subtitles may keep their original placement.',
			'subtitlingStyling.anchorToScreen' => 'Anchor to Screen',
			'subtitlingStyling.anchorToScreenDescription' => 'Show text subtitles in the black bars below widescreen video',
			'subtitlingStyling.bold' => 'Bold',
			'subtitlingStyling.italic' => 'Italic',
			'subtitlingStyling.renderResolution' => 'Render Resolution',
			'subtitlingStyling.renderResolutionScreen' => 'Screen resolution',
			'subtitlingStyling.renderResolutionVideo' => 'Video resolution',
			'mpvConfig.title' => 'mpv.conf',
			'mpvConfig.description' => 'Advanced video player settings',
			'mpvConfig.presets' => 'Presets',
			'mpvConfig.noPresets' => 'No saved presets',
			'mpvConfig.saveAsPreset' => 'Save as Preset...',
			'mpvConfig.presetName' => 'Preset Name',
			'mpvConfig.presetNameHint' => 'Enter a name for this preset',
			'mpvConfig.loadPreset' => 'Load',
			'mpvConfig.deletePreset' => 'Delete',
			'mpvConfig.presetSaved' => 'Preset saved',
			'mpvConfig.presetLoaded' => 'Preset loaded',
			'mpvConfig.presetDeleted' => 'Preset deleted',
			'mpvConfig.confirmDeletePreset' => 'Are you sure you want to delete this preset?',
			'mpvConfig.configPlaceholder' => 'gpu-api=vulkan\nhwdec=auto\n# comment',
			'mpvConfig.lineHint' => 'option=value',
			'mpvConfig.addLine' => 'Add line',
			'mpvConfig.removeLine' => 'Remove line',
			'mpvConfig.embeddedVoHint' => 'vo, gpu-context and gpu-api are ignored on Linux: embedded video always renders through vo=libmpv on the video plane, and gpu-next (which compute shaders like ArtCNN need) cannot run embedded.',
			'dialog.confirmAction' => 'Confirm Action',
			'profiles.addPlezTVProfile' => 'Add PlenTV profile',
			'profiles.switchingProfile' => 'Switching profile…',
			'profiles.deleteThisProfileTitle' => 'Delete this profile?',
			'profiles.deleteThisProfileMessage' => ({required Object displayName}) => 'Remove ${displayName}. Connections aren\'t affected.',
			'profiles.active' => 'Active',
			'profiles.manage' => 'Manage',
			'profiles.delete' => 'Delete',
			'profiles.signOut' => 'Sign out',
			'profiles.signOutPlexTitle' => 'Sign out of Plex?',
			'profiles.signOutPlexMessage' => ({required Object displayName}) => 'Remove ${displayName} and all Plex Home users? Sign back in anytime.',
			'profiles.signOutPlexDeleteDownloads' => 'Also delete downloads',
			'profiles.signOutPlexDeleteDownloadsDescription' => 'Otherwise they stay on this device and come back when you sign back in to this account.',
			'profiles.signOutPlexAccount' => ({required Object displayName}) => 'Sign out of ${displayName}',
			'profiles.signedOutPlex' => 'Signed out of Plex.',
			'profiles.signOutFailed' => 'Sign out failed.',
			'profiles.sectionTitle' => 'Profiles',
			'profiles.summarySingle' => 'Add profiles to mix managed users and local identities',
			'profiles.summaryMultipleWithActive' => ({required Object count, required Object activeName}) => '${count} profiles · active: ${activeName}',
			'profiles.summaryMultiple' => ({required Object count}) => '${count} profiles',
			'profiles.removeConnectionTitle' => 'Remove connection?',
			'profiles.removeConnectionMessage' => ({required Object displayName, required Object connectionLabel}) => 'Remove ${displayName}\'s access to ${connectionLabel}. Other profiles keep it.',
			'profiles.deleteProfileTitle' => 'Delete profile?',
			'profiles.deleteProfileMessage' => ({required Object displayName}) => 'Remove ${displayName} and its connections. Servers stay available.',
			'profiles.profileNameLabel' => 'Profile name',
			'profiles.pinProtectionLabel' => 'PIN protection',
			'profiles.pinManagedByPlex' => 'PIN managed by Plex. Edit on plex.tv.',
			'profiles.noPinSetEditOnPlex' => 'No PIN set. To require one, edit the home user on plex.tv.',
			'profiles.setPin' => 'Set PIN',
			'profiles.setPinTitle' => 'Set PIN',
			'profiles.confirmPinTitle' => 'Confirm PIN',
			'profiles.pinSet' => 'PIN set',
			'profiles.changePin' => 'Change',
			'profiles.removePin' => 'Remove',
			'profiles.removePinTitle' => 'Remove the PIN?',
			'profiles.removePinMessage' => 'Anyone will be able to open this profile without a PIN.',
			'profiles.connectionsLabel' => 'Connections',
			'profiles.add' => 'Add',
			'profiles.deleteProfileButton' => 'Delete profile',
			'profiles.noConnectionsHint' => 'No connections — add one to use this profile.',
			'profiles.noConnections' => 'No connections',
			'profiles.plexHomeAccount' => 'Plex Home account',
			'profiles.plexAccountChip' => ({required Object account}) => 'Plex account: ${account}',
			'profiles.plexAccountUserChip' => ({required Object user, required Object account}) => '${user} via ${account}',
			'profiles.connectionDefault' => 'Default',
			'profiles.connectionAs' => ({required Object displayName}) => 'as ${displayName}',
			'profiles.makeDefault' => 'Make default',
			'profiles.removeConnection' => 'Remove',
			'profiles.profileRenamed' => 'Profile renamed.',
			'profiles.borrowAddTo' => ({required Object displayName}) => 'Add to ${displayName}',
			'profiles.borrowExplain' => 'Borrow another profile\'s connection. PIN-protected profiles require a PIN.',
			'profiles.borrowEmpty' => 'Nothing to borrow yet.',
			'profiles.borrowEmptySubtitle' => 'Connect Plex, Jellyfin, or Emby to another profile first.',
			'profiles.borrowLoadFailed' => 'Available connections could not be loaded. Try again.',
			'profiles.borrowFromProfile' => ({required Object displayName}) => 'From ${displayName}',
			'profiles.borrowConnectionBorrowed' => 'Connection borrowed.',
			'profiles.borrowFailed' => 'Failed to borrow connection.',
			'profiles.borrowIptvNotSupported' => 'IPTV connections can\'t be borrowed yet.',
			'profiles.incorrectPin' => 'Incorrect PIN.',
			'profiles.incorrectPinTryAgain' => 'Incorrect PIN. Please try again.',
			'profiles.sourceProfileMissingParentAccount' => 'Source profile is missing its parent account.',
			'profiles.failedToLoadHomeUsers' => 'Could not load your Plex Home users. Check your connection and try again.',
			'profiles.failedToVerifyPin' => 'Failed to verify PIN.',
			'profiles.newProfile' => 'New profile',
			'profiles.profileNameHint' => 'e.g. Guests, Kids, Family Room',
			'profiles.pinProtectionOptional' => 'PIN protection (optional)',
			'profiles.pinExplain' => '4-digit PIN required to switch profiles.',
			'profiles.continueButton' => 'Continue',
			'profiles.pinsDontMatch' => 'PINs don\'t match',
			'profiles.tokenIdentityMismatch' => 'The Plex profile token resolved to an unexpected server',
			'connections.sectionTitle' => 'Connections',
			'connections.addConnection' => 'Add connection',
			'connections.addConnectionSubtitleNoProfile' => 'Sign in with Plex or connect a Jellyfin or Emby server',
			'connections.addConnectionSubtitleScoped' => ({required Object displayName}) => 'Add to ${displayName}: Plex, Jellyfin, Emby, or another profile connection',
			'connections.sessionExpiredOne' => ({required Object name}) => 'Session expired for ${name}',
			'connections.sessionExpiredMany' => ({required Object count}) => 'Session expired for ${count} servers',
			'connections.accessDeniedOne' => ({required Object name}) => '${name} refused access for this account',
			'connections.accessDeniedMany' => ({required Object count}) => '${count} servers refused access for this account',
			'connections.accessDeniedViewRefusals' => 'View refusals',
			'connections.accessDeniedHint' => 'The panel refused this account on this network. It works on mobile data — check Connection refusals in Settings to see what it said.',
			'connections.signInAgain' => 'Sign in again',
			'connections.editMediaBrowserTitle' => ({required Object product}) => 'Edit ${product} connection',
			'connections.editMediaBrowserIntro' => ({required Object serverName}) => 'Add or remove URLs for ${serverName}. PlenTV will use the reachable URL with the lowest latency.',
			'accountPreferences.sectionTitle' => 'Account preferences',
			'accountPreferences.hubSubtitleSingle' => ({required Object account}) => 'Audio, subtitle and library options saved on ${account}',
			'accountPreferences.hubSubtitleMultiple' => ({required Object count}) => 'Audio, subtitle and library options saved on ${count} accounts',
			'accountPreferences.pickAccount' => 'Every account stores its own preferences. Pick the one to edit.',
			'accountPreferences.storedOnAccount' => 'These options are saved on the account itself, so every app signed in to it uses them — including PlenTV on your other devices.',
			'accountPreferences.noAccounts' => 'No accounts to configure',
			'accountPreferences.noAccountsHint' => 'Sign in to Plex, or connect a Jellyfin or Emby server, and the preferences stored on that account show up here.',
			'accountPreferences.unavailable' => 'Can\'t reach this account',
			'accountPreferences.loadFailed' => 'Couldn\'t load these preferences',
			'accountPreferences.noPreference' => 'No preference',
			'accountPreferences.notSet' => 'Not set',
			'accountPreferences.groups.audioAndSubtitles' => 'Audio & subtitles',
			'accountPreferences.groups.libraryDisplay' => 'Library',
			'accountPreferences.groups.personalMedia' => 'Personal media',
			'accountPreferences.preferredAudioLanguage' => 'Preferred audio language',
			'accountPreferences.autoSelectAudio' => 'Choose audio by language',
			'accountPreferences.autoSelectAudioDescription' => 'Off keeps whatever audio track the file marks as default.',
			'accountPreferences.preferredSubtitleLanguage' => 'Preferred subtitle language',
			'accountPreferences.subtitleMode' => 'Turn subtitles on',
			'accountPreferences.subtitleModes.none' => 'Manually selected',
			'accountPreferences.subtitleModes.noneDescription' => 'Never turn subtitles on by itself.',
			'accountPreferences.subtitleModes.defaultMode' => 'Follow the track flags',
			'accountPreferences.subtitleModes.defaultModeDescription' => 'Use the default and forced flags stored on each subtitle track.',
			'accountPreferences.subtitleModes.always' => 'Always enabled',
			'accountPreferences.subtitleModes.alwaysDescription' => 'Turn on a subtitle track in the preferred language whenever one exists.',
			'accountPreferences.subtitleModes.onlyForced' => 'Only forced subtitles',
			'accountPreferences.subtitleModes.onlyForcedDescription' => 'Load only the tracks marked as forced.',
			'accountPreferences.subtitleModes.smart' => 'Shown with foreign audio',
			'accountPreferences.subtitleModes.smartDescription' => 'Turn subtitles on only when the audio is in another language.',
			'accountPreferences.subtitleAccessibility' => 'SDH subtitles',
			'accountPreferences.subtitleAccessibilityOptions.preferNonSdh' => 'Prefer non-SDH subtitles',
			'accountPreferences.subtitleAccessibilityOptions.preferSdh' => 'Prefer SDH subtitles',
			'accountPreferences.subtitleAccessibilityOptions.onlySdh' => 'Only SDH subtitles',
			'accountPreferences.subtitleAccessibilityOptions.onlyNonSdh' => 'Only non-SDH subtitles',
			'accountPreferences.forcedSubtitles' => 'Forced subtitles',
			'accountPreferences.forcedSubtitleOptions.preferNonForced' => 'Prefer non-forced subtitles',
			'accountPreferences.forcedSubtitleOptions.preferForced' => 'Prefer forced subtitles',
			'accountPreferences.forcedSubtitleOptions.onlyForced' => 'Only forced subtitles',
			'accountPreferences.forcedSubtitleOptions.onlyNonForced' => 'Only non-forced subtitles',
			'accountPreferences.displayMissingEpisodes' => 'Show missing episodes',
			'accountPreferences.displayMissingEpisodesDescription' => 'List episodes the server knows about but has no file for.',
			'accountPreferences.hidePlayedInLatest' => 'Hide watched items in Latest',
			'accountPreferences.hidePlayedInLatestDescription' => 'Leave items you have already watched out of the server\'s Latest rows.',
			'accountPreferences.displayCollectionsView' => 'Show the Collections view',
			'accountPreferences.displayCollectionsViewDescription' => 'Offer the server\'s Collections view alongside your libraries.',
			'accountPreferences.rewatchingInNextUp' => 'Keep rewatched shows in Next Up',
			'accountPreferences.rewatchingInNextUpDescription' => 'Once you finish a show, start it again and Next Up follows the rewatch instead of dropping the show.',
			'accountPreferences.watchedIndicator' => 'Watched indicators',
			'accountPreferences.watchedIndicatorOptions.none' => 'Never',
			'accountPreferences.watchedIndicatorOptions.moviesAndShows' => 'Movies and TV shows',
			'accountPreferences.watchedIndicatorOptions.movies' => 'Movies only',
			'accountPreferences.watchedIndicatorOptions.shows' => 'TV shows only',
			'accountPreferences.mediaReviewsVisibility' => 'Ratings & reviews',
			'accountPreferences.mediaReviewsOptions.usersAndCritics' => 'Users and critics',
			'accountPreferences.mediaReviewsOptions.usersOnly' => 'Users only',
			'accountPreferences.mediaReviewsOptions.criticsOnly' => 'Critics only',
			'accountPreferences.mediaReviewsOptions.nobody' => 'Hidden',
			'discover.title' => 'Discover',
			'discover.noContentAvailable' => 'No content available',
			'discover.addMediaToLibraries' => 'Add some media to your libraries',
			'discover.continueWatching' => 'Continue Watching',
			'discover.continueWatchingIn' => ({required Object library}) => 'Continue Watching in ${library}',
			'discover.nextUp' => 'Next Up',
			'discover.nextUpIn' => ({required Object library}) => 'Next Up in ${library}',
			'discover.recentlyAdded' => 'Recently Added',
			'discover.recentlyAddedIn' => ({required Object library}) => 'Recently Added in ${library}',
			'discover.latestAlbumsIn' => ({required Object library}) => 'Latest Albums in ${library}',
			'discover.recentlyPlayedIn' => ({required Object library}) => 'Recently Played in ${library}',
			'discover.mostPlayedIn' => ({required Object library}) => 'Most Played in ${library}',
			'discover.playEpisode' => ({required Object season, required Object episode}) => 'S${season}E${episode}',
			'discover.overview' => 'Overview',
			'discover.cast' => 'Cast',
			'discover.extras' => 'Trailers & Extras',
			'discover.studio' => 'Studio',
			'discover.rating' => 'Rating',
			'discover.director' => 'Director',
			'discover.directors' => 'Directors',
			'discover.movie' => 'Movie',
			'discover.tvShow' => 'TV Show',
			'discover.minutesLeft' => ({required Object minutes}) => '${minutes} min left',
			'discover.moreLikeThis' => 'More Like This',
			'discover.selectVersion' => 'Select Version',
			'discover.titleCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} title', other: '${n} titles', ), 
			'discover.person.born' => 'Born',
			'discover.person.died' => 'Died',
			'discover.person.birthplace' => 'Birthplace',
			'discover.person.dateWithAge' => ({required Object date, required Object age}) => '${date} (age ${age})',
			'discover.person.dateWithAgeAtDeath' => ({required Object date, required Object age}) => '${date} (aged ${age})',
			'emergencyDebugLogSaver.title' => 'Emergency Debug Log Saver',
			'emergencyDebugLogSaver.body' => 'PlenTV has crashed several times. You can save an emergency debug log and send it to us, or continue starting up as usual.',
			'emergencyDebugLogSaver.saveDebugLog' => 'Save debug log',
			'emergencyDebugLogSaver.continueStartup' => 'Continue startup',
			'emergencyDebugLogSaver.continueWithoutIptv' => 'Continue without IPTV',
			'emergencyDebugLogSaver.saveInAppFolder' => 'Save in the app folder',
			'emergencyDebugLogSaver.noPermissionNeeded' => 'No special permission is needed — choose where to save the file, or save it in the app folder.',
			'emergencyDebugLogSaver.savedTo' => 'Saved to:',
			'emergencyDebugLogSaver.restartPlezTv' => 'Restart PlenTV',
			'emergencyDebugLogSaver.saveFailed' => 'Could not save the debug log — try saving it in the app folder instead.',
			'emergencyDebugLogSaver.submitDebugLog' => 'Submit debug log to GitHub',
			'emergencyDebugLogSaver.submitDebugLogFailed' => 'Couldn\'t submit the log — check your connection and try again, or save it instead.',
			'emergencyDebugLogSaver.submitDebugLogSubmitted' => 'Log submitted to GitHub:',
			'errors.searchFailed' => ({required Object error}) => 'Search failed: ${error}',
			'errors.searchUnavailable' => 'Search could not reach any media server.',
			'errors.connectionTimeout' => ({required Object context}) => 'Connection timeout while loading ${context}',
			'errors.connectionFailed' => 'Unable to connect to media server',
			'errors.unableToLoad' => ({required Object context}) => 'Unable to load ${context}. Please try again.',
			'errors.noClientAvailable' => 'No client available',
			'errors.pleaseEnterToken' => 'Please enter a token',
			'errors.invalidToken' => 'Invalid token',
			'errors.failedToVerifyToken' => ({required Object error}) => 'Failed to verify token: ${error}',
			'errors.failedToSwitchProfile' => ({required Object displayName}) => 'Failed to switch to ${displayName}',
			'errors.failedToDeleteProfile' => ({required Object displayName}) => 'Failed to delete ${displayName}',
			'errors.failedToRate' => 'Couldn\'t update rating',
			'errors.reasonTimedOut' => 'the connection timed out',
			'errors.reasonUnreachable' => 'the server could not be reached',
			'errors.reasonRefused' => 'the server refused the request',
			'errors.reasonNotFound' => 'the item is no longer on the server',
			'errors.reasonServerError' => 'the server reported an error',
			'errors.reasonCancelled' => 'the request was cancelled',
			'errors.reasonUnexpected' => 'an unexpected error occurred',
			'libraries.title' => 'Libraries',
			'libraries.fallbackTitle' => 'Library',
			'libraries.scanLibraryFiles' => 'Scan Library Files',
			'libraries.scanLibrary' => 'Scan Library',
			'libraries.analyze' => 'Analyze',
			'libraries.analyzeLibrary' => 'Analyze Library',
			'libraries.refreshMetadata' => 'Refresh Metadata',
			'libraries.emptyTrash' => 'Empty Trash',
			'libraries.emptyingTrash' => ({required Object title}) => 'Emptying trash for "${title}"...',
			'libraries.trashEmptied' => ({required Object title}) => 'Trash emptied for "${title}"',
			'libraries.failedToEmptyTrash' => ({required Object error}) => 'Failed to empty trash: ${error}',
			'libraries.analyzing' => ({required Object title}) => 'Analyzing "${title}"...',
			'libraries.analysisStarted' => ({required Object title}) => 'Analysis started for "${title}"',
			'libraries.failedToAnalyze' => ({required Object error}) => 'Failed to analyze library: ${error}',
			'libraries.noLibrariesFound' => 'No libraries found',
			'libraries.allLibrariesHidden' => 'All libraries are hidden',
			'libraries.hiddenLibrariesCount' => ({required Object count}) => 'Hidden libraries (${count})',
			'libraries.thisLibraryIsEmpty' => 'This library is empty',
			'libraries.noItemsMatchFilters' => 'No items match the active filters',
			'libraries.resetFilters' => 'Reset filters',
			'libraries.all' => 'All',
			'libraries.clearAll' => 'Clear All',
			'libraries.scanLibraryConfirm' => ({required Object title}) => 'Are you sure you want to scan "${title}"?',
			'libraries.analyzeLibraryConfirm' => ({required Object title}) => 'Are you sure you want to analyze "${title}"?',
			'libraries.refreshMetadataConfirm' => ({required Object title}) => 'Are you sure you want to refresh metadata for "${title}"?',
			'libraries.emptyTrashConfirm' => ({required Object title}) => 'Are you sure you want to empty trash for "${title}"?',
			'libraries.manageLibraries' => 'Manage Libraries',
			'libraries.sort' => 'Sort',
			'libraries.sortBy' => 'Sort By',
			'libraries.filters' => 'Filters',
			'libraries.confirmActionMessage' => 'Are you sure you want to perform this action?',
			'libraries.showLibrary' => 'Show library',
			'libraries.hideLibrary' => 'Hide library',
			'libraries.libraryOptions' => 'Library options',
			'libraries.content' => 'library content',
			'libraries.selectLibrary' => 'Select library',
			'libraries.filtersWithCount' => ({required Object count}) => 'Filters (${count})',
			'libraries.noRecommendations' => 'No recommendations available',
			'libraries.noCollections' => 'No collections in this library',
			'libraries.noFoldersFound' => 'No folders found',
			'libraries.folders' => 'folders',
			'libraries.tabs.recommended' => 'Recommended',
			'libraries.tabs.browse' => 'Browse',
			'libraries.tabs.collections' => 'Collections',
			'libraries.tabs.playlists' => 'Playlists',
			'libraries.tabs.categories' => 'Categories',
			'libraries.tabs.favorites' => 'Favourites',
			'libraries.tabs.genres' => 'Genres',
			'libraries.groupings.title' => 'Grouping',
			'libraries.groupings.all' => 'All',
			'libraries.groupings.movies' => 'Movies',
			'libraries.groupings.shows' => 'TV Shows',
			'libraries.groupings.seasons' => 'Seasons',
			'libraries.groupings.episodes' => 'Episodes',
			'libraries.groupings.artists' => 'Artists',
			'libraries.groupings.albums' => 'Albums',
			'libraries.groupings.tracks' => 'Tracks',
			'libraries.groupings.folders' => 'Folders',
			'libraries.filterCategories.genre' => 'Genre',
			'libraries.filterCategories.year' => 'Year',
			'libraries.filterCategories.contentRating' => 'Content Rating',
			'libraries.filterCategories.tag' => 'Tag',
			'libraries.filterCategories.unwatched' => 'Unwatched',
			'libraries.filterCategories.unplayed' => 'Unplayed',
			'libraries.filterCategories.favorites' => 'Favorites',
			'libraries.filterCategories.filePath' => 'File Path',
			'libraries.sortLabels.title' => 'Title',
			'libraries.sortLabels.dateAdded' => 'Date Added',
			'libraries.sortLabels.releaseDate' => 'Release Date',
			'libraries.sortLabels.rating' => 'Rating',
			'libraries.sortLabels.communityRating' => 'Community Rating',
			'libraries.sortLabels.criticRating' => 'Critic Rating',
			'libraries.sortLabels.userRating' => 'User Rating',
			'libraries.sortLabels.datePlayed' => 'Date Played',
			'libraries.sortLabels.playCount' => 'Play Count',
			'libraries.sortLabels.productionYear' => 'Production Year',
			'libraries.sortLabels.runtime' => 'Runtime',
			'libraries.sortLabels.officialRating' => 'Official Rating',
			'libraries.sortLabels.premiereDate' => 'Premiere Date',
			'libraries.sortLabels.startDate' => 'Start Date',
			'libraries.sortLabels.airTime' => 'Air Time',
			'libraries.sortLabels.studio' => 'Studio',
			'libraries.sortLabels.random' => 'Random',
			'libraries.sortLabels.dateShared' => 'Date Shared',
			'libraries.sortLabels.latestEpisodeAirDate' => 'Latest Episode Air Date',
			'libraries.sortLabels.lastEpisodeDateAdded' => 'Last Episode Date Added',
			'libraries.sortLabels.dateDownloaded' => 'Date Downloaded',
			'libraries.sortLabels.size' => 'Size',
			'libraries.sortLabels.library' => 'Library',
			'libraries.advancedFilters.include' => 'Include',
			'libraries.advancedFilters.exclude' => 'Exclude',
			'libraries.advancedFilters.any' => 'Any',
			'libraries.advancedFilters.yes' => 'Yes',
			'libraries.advancedFilters.no' => 'No',
			'libraries.advancedFilters.not' => ({required Object value}) => 'Not ${value}',
			'libraries.advancedFilters.valueCount' => ({required Object count}) => '${count} selected',
			'libraries.advancedFilters.valueCountExcluded' => ({required Object count}) => '${count} excluded',
			'libraries.advancedFilters.searchValues' => 'Search values',
			'libraries.advancedFilters.noValues' => 'No values',
			'libraries.advancedFilters.matchContains' => 'Contains',
			'libraries.advancedFilters.matchNotContains' => 'Does not contain',
			'libraries.advancedFilters.matchIs' => 'Is',
			'libraries.advancedFilters.matchIsNot' => 'Is not',
			'libraries.advancedFilters.matchBeginsWith' => 'Begins with',
			'libraries.advancedFilters.matchEndsWith' => 'Ends with',
			'libraries.advancedFilters.textHint' => 'Type to match',
			'libraries.advancedFilters.from' => 'From',
			'libraries.advancedFilters.to' => 'To',
			'libraries.advancedFilters.range' => ({required Object from, required Object to}) => '${from} to ${to}',
			'libraries.advancedFilters.atLeast' => ({required Object value}) => '${value} and up',
			'libraries.advancedFilters.atMost' => ({required Object value}) => 'Up to ${value}',
			'libraries.advancedFilters.dateLastDays' => ({required Object count}) => 'Last ${count} days',
			'libraries.advancedFilters.dateLastYear' => 'Past year',
			'libraries.advancedFilters.dateOlderThanDays' => ({required Object count}) => 'Older than ${count} days',
			'libraries.advancedFilters.dateOlderThanYear' => 'Older than a year',
			'libraries.noCategories' => 'No categories in this library',
			'libraries.categoryItemCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} item', other: '${n} items', ), 
			'libraries.noFavorites' => 'No favourites yet — long-press a movie or show to add it here.',
			'libraries.shuffleLibrary' => 'Shuffle library',
			'libraries.noGenres' => 'No genres in this library',
			'about.changelog2295.0' => 'Debug logging now always saves to a file on the device — there is no logging switch any more',
			'about.changelog2295.1' => 'After three starts in a row that never finish loading, the app saves a debug file by itself, in the app\'s folder on the device\'s storage, so a crashing TV leaves evidence behind',
			'about.changelog2295.2' => 'Settings → Logs shows the last automatically saved debug file, its location, and a Share button — and the debug export is now a labelled row, not a bare download icon',
			'about.changelog2295.3' => 'The debug file now opens with a short summary (app version, device, memory, last crash, failed starts) and then the full log — nothing is trimmed',
			'about.changelog2300.0' => 'The guide no longer says \'No information available\' for a channel the big guide hasn\'t been checked for yet — on a cold guide open the big guide now starts on the first channel the quick guide can\'t answer, instead of waiting up to a minute',
			'about.changelog2300.1' => 'A guide row no longer goes blank while its listings reload — while the reload is in flight the row shows the loading spinner instead of empty background',
			'about.changelog2300.2' => 'Name matching now ignores the words \'channel\' and \'tv\', so \'FOX NEWS\' meets a guide entry called \'FOX NEWS CHANNEL\'',
			'about.changelog2300.3' => 'The channels, programmes, and Reload counts all stay the same as before — this build fixes what the guide shows, not how much of the guide the feed covers',
			'about.changelog2298.0' => 'The TV guide now keeps only the channels you are looking at, instead of holding the whole guide in memory — the rest is read from the saved guide file when you scroll to it',
			'about.changelog2298.1' => 'The guide waits for the quick channel info to answer before it starts the big guide download, so opening the guide no longer starts a huge download right away',
			'about.changelog2298.2' => 'On a low-memory TV the guide waits until you scroll before it loads the big guide at all',
			'about.changelog2298.3' => 'The channels, programmes, and Reload counts all stay the same as before',
			'about.changelog2301.0' => 'If the quick channel info is slow to answer, the guide no longer gives up on it and leaves the row empty for a day — it keeps waiting in the background and fills the row in when the answer arrives',
			'about.changelog2301.1' => 'The guide now also understands channel info that arrives in a slightly different shape from the provider, so those rows show programmes instead of staying empty',
			'about.changelog2301.2' => 'Reloading the TV details now records how the big guide was downloaded — its size, what changed, and which name it was asked under — so the report can say what the provider actually sent',
			'about.changelog2301.3' => 'If you open the guide while something is playing and the rows stay empty, they now fill in by themselves when playback stops, instead of waiting until you reopen the guide',
			'about.changelog2301.4' => 'The Reload report now also says how many of the first 200 guide rows actually show programmes, next to the big-guide count',
			'about.changelog2299.0' => 'If the app fails to start three times in a row, it now opens an emergency debug log saver instead of crashing again — save the log and send it to us, or continue starting up as usual',
			'about.changelog2299.1' => 'The saver asks where to save the file — the system save picker, or the app folder — and no special permission is needed for either one',
			'about.changelog2299.2' => 'After saving you can share the file, restart the app, or close the app; skipping the saver resets the counter and starts up normally',
			'about.changelog2299.3' => 'The debug log itself is unchanged — a short summary first, then the full log, settings, memory and last crash',
			'about.changelog2304.0' => 'Live TV now loads the TV guide in the background, so scrolling the guide no longer stutters while the guide is still loading',
			'about.changelog2304.1' => 'Refreshing the catalog no longer holds the whole channel and movie list in memory twice, so the app uses less memory at its peak',
			'about.changelog2304.2' => 'Big jobs, refreshing the catalog, loading the guide and loading the home screen, now run one at a time instead of all at once, so the app uses less memory when it is busy',
			'about.changelog2304.3' => 'The guide opens faster and uses less memory: it no longer rebuilds the whole channel list every time it fetches one channel\'s programmes',
			'about.changelog2304.4' => 'Scrolling the guide is smoother: the guide no longer re-adds up all its row heights on every scroll frame, and rows repaint only when they change',
			'about.changelog2304.5' => 'Pictures in lists now wait until you stop scrolling before loading, so scrolling stays smooth and uses less memory',
			'about.changelog2304.6' => 'Posters and backdrops on a TV now decode at a smaller size, so scrolling through movies is smoother and uses less memory',
			'about.changelog2304.7' => 'Live channels can now switch faster with the new \'Live low-latency zapping\' setting in Playback settings (may stutter on slow Wi-Fi)',
			_ => null,
		} ?? switch (path) {
			'about.changelog2304.8' => 'Live channels at 25 frames a second now play smoother on 120 Hz phone screens',
			'about.changelog2304.9' => 'Live channels switch faster: the app now remembers when a channel\'s picture format was rejected, instead of trying and failing again on every switch',
			'about.changelog2304.10' => 'The app now frees memory more eagerly after big jobs, so the next big job starts from a lower memory level',
			'about.changelog2304.11' => 'Starting a video now frees memory first, so playback starts from a lower memory level',
			'about.changelog2304.12' => 'Downloads now load their details a few at a time instead of all at once, so the app uses less memory at startup',
			'about.changelog2304.13' => 'The optional ExoPlayer player now gives memory back when the phone is under pressure, like the main player already does',
			'about.changelog2305.0' => 'The app is now built as a release build instead of a debug build, so it is smaller and starts faster',
			'about.changelog2305.1' => 'When storage is nearly full the app now limits the guide and artwork instead of filling the disk, and refuses a catalog refresh that cannot fit',
			'about.changelog2305.2' => 'After three crashes the rescue screen now offers opening the app without IPTV, so a bad guide cannot trap you at startup',
			'about.changelog2305.3' => 'Refreshing the catalog and guide no longer holds whole downloads in memory, fixing the crash that could close the app during a refresh',
			'about.changelog2305.4' => 'On a slow or flaky connection the TV guide download now picks up where it stopped instead of starting over, and shows its progress while it downloads',
			'about.changelog2305.5' => 'A catalog sync that is interrupted now picks up where it stopped instead of starting over, and on mobile data it waits for Wi-Fi unless you allow it',
			'about.changelog2305.6' => 'Updating the app now resumes a stalled download instead of starting over, and warns you before downloading if your storage is nearly full',
			'about.changelog2305.7' => 'Series details now load on a slow connection instead of giving up after 30 seconds',
			'about.changelog2305.8' => 'Updates now download just the version made for your device instead of one file for every device, so the download is smaller',
			'about.changelog2305.9' => 'The app now knows what kind of device it is on — a small stick, a low-memory TV, or a powerful phone — and sizes its memory, guide, and pictures to fit',
			'about.changelog2305.10' => 'On very low-memory devices the app now loads only live TV, search, favourites and playback at startup, and offers to load the rest when you tap Load more',
			'about.changelog2305.11' => 'On low-memory devices the app now holds back extra work until after the first screen, so it opens sooner and is less likely to be closed by the system while starting',
			'about.changelog2305.12' => 'Starting up now shows how long each server has been connecting, instead of a silent spinner, and a slow server no longer holds the app on the loading screen for twice as long',
			'about.changelog2305.13' => 'Searching and scrolling no longer freeze while a catalog sync is running',
			'about.changelog2305.14' => 'Searching on a slow device no longer lags behind your typing',
			'about.changelog2305.15' => 'Posters now show a small preview first instead of staying blank until the full picture loads',
			'about.changelog2305.16' => 'A new one-tap \'Low-end mode\' in IPTV settings applies the low-end defaults at once, and restores your old settings when you tap it again',
			'about.changelog2305.17' => 'If the TV service cannot be reached on your Wi-Fi, IPTV settings now says so and offers a Retry button instead of silently trying again on every launch',
			'about.changelog2305.18' => 'Switching catalog mode now asks first, because it re-downloads the whole catalog (about 1.5 GB)',
			'about.changelog2305.19' => 'The guide now says when it is out of date, with a button to reload it, and if a catalog sync fails, IPTV settings now says why in plain words',
			'about.changelog2305.20' => 'On very low-memory devices the catalog only syncs when you tap Sync now, and IPTV settings says so plainly',
			'about.changelog2305.21' => 'A channel that has to use software decoding now warns you it may stutter, instead of stuttering with no explanation',
			'about.changelog2305.22' => 'If a catch-up programme was not recorded, the player now says so and offers to watch live instead of silently jumping to live TV, and if the line is busy because someone at home is watching, it says the line is busy instead of saying the recording is missing',
			'about.changelog2305.23' => 'New trial setting on TV: run menus and the guide at 1080p and switch to 4K only while video plays',
			'about.changelog2305.24' => 'New trial setting on TV: draw the interface straight to a surface instead of a texture',
			'about.changelog2305.25' => 'On narrow phones the bottom bar now shows icons only so all six tabs fit',
			'about.changelog2305.26' => 'Text size on TV is now capped so large-text settings no longer break the guide layout',
			'about.changelog2305.27' => 'The debug export now says which memory tier your device is on and why, and records memory at each startup step',
			'about.changelog2305.28' => 'A new \'Benchmark mode\' switch in Settings, Logs records a fixed test run for measuring performance',
			'about.changelog2327.0' => 'Fixed: downloaded TV episodes now sit under the right season in Downloads — episodes from different seasons used to pile into a single season',
			'about.changelog2327.1' => 'Fixed: opening Downloads with a lot of saved episodes is faster — the app now reads their details in one go instead of one at a time',
			'about.changelog2327.2' => 'Fixed: the TV guide\'s \'last updated\' time now only moves when new programmes actually arrive — an empty guide check no longer stamps a fresh time',
			'about.changelog2327.3' => 'Fixed: importing a very large channel list now reads it line by line instead of holding the whole file in memory, and a damaged line no longer blocks the import',
			'about.changelog2327.4' => 'Fixed: opening a TV service\'s movie or series hub now loads page by page instead of building the whole catalogue at once',
			'about.changelog2327.5' => 'Fixed: lists now load in pages sized to your device, so low-memory TVs and phones stay smoother while browsing',
			'about.changelog2327.6' => 'Fixed: flipping through the episodes of a season is faster — the list is built once and reused instead of rebuilt on every page',
			'about.changelog2327.7' => 'Fixed: on low-memory devices the subtitle picture cache is now capped, so styled subtitles use less memory while playing',
			'about.changelog2327.8' => 'New: the preview pictures you see while dragging the seek bar now only download when you actually drag — opening a video no longer downloads them for viewers who never scrub',
			'about.changelog2327.9' => 'Fixed: on low-memory devices the player now caps how far ahead it caches a stream by time as well as size',
			'about.changelog2327.10' => 'Cleanup: removed leftover unused code from the 2.26.0 update',
			'about.changelog2328.0' => 'New: PlenTV is the new name — same app, new name and icon',
			'about.changelog2328.1' => 'New: this is a fresh install as a new app — back up from the old app, install PlenTV, restore the backup. Your old backups still restore, and old links still open',
			'about.changelog2328.2' => 'New: Quest headsets are now detected, so the controller thumbstick scrolls the right way',
			'about.changelog2328.3' => 'New: bug reports and debug logs now go to our own GitHub issues',
			'about.changelog2328.4' => 'New: downloads now save to your Downloads folder, so you can find them in the Files app',
			'about.changelog2328.5' => 'Removed: the app no longer points at the old services or funding page',
			'about.changelog2328.6' => 'Cleanup: the unused crash-reporting code is gone',
			'about.changelog2329.0' => 'Fixed: TV show pages now show the details your TV service already sends — poster art, genres, cast, director, year and episode length — instead of a bare title and a star score',
			'about.changelog2329.1' => 'Fixed: episode rows now show their own still image, and fall back to the show\'s poster when a still is missing, instead of a black placeholder',
			'about.changelog2329.2' => 'Fixed: movie pages now show an Overview with plot, cast, director, genres, year and runtime',
			'about.changelog2329.3' => 'New: movie pages now show Rotten Tomatoes, IMDb, TMDB, Metacritic and Letterboxd scores, like Plex does',
			'about.changelog2329.4' => 'Fixed: the Discover banner and Continue Watching cards now show the show\'s art instead of a black panel',
			'about.changelog2343.0' => 'New: the Super Spoof page now also holds the six Advanced settings (MPEG-TS, Prefer IPv4, VPN, tunnel and MASQUE transport, Reset) so they are all in one place; Backup and Restore now cover every setting including IPTV; Favourites is the first tab in IPTV libraries and shows on the home page; closing a video now stops its stream straight away, a show left playing in the background stops after a short while unless it is in the pop-out player, and a stalled live channel now fails instead of spinning forever; and long-pressing a title in Explore now has a Search this title option that opens Search and runs it for you',
			'about.changelog2370.0' => 'Fixed: if the backup picker can\'t open PlenTV\'s own "Allow access to all files" page in settings, it now tries the app\'s own settings page, then the list of apps, then Settings itself instead of giving up — so on phones, Samsung and Quest it lands somewhere useful instead of nowhere. On the older Fire TV Stick, where that page doesn\'t exist at all, the picker now asks for storage permission right in the app instead of sending you to settings, and if you say no it tells you the way through the Stick\'s own menus: Settings, then Applications, then Manage Installed Applications, then PlenTV, then Permissions. The app still can\'t flip the switch for you — you turn it on yourself, on that page. Nothing else changes.',
			'about.changelog2369.0' => 'New: on the Logs screen, press and hold Submit log to GitHub to add a short description first — what you were doing, or what to look for — and it is sent at the top of the GitHub issue with the log. A normal tap still sends the log straight away with no extra prompt. Fixed: importing a large TiviMate backup no longer runs out of memory on the TV — the backup is now decoded and unzipped from its file a piece at a time instead of being held in memory several times over. Also fixed: the backup picker now takes you straight to PlenTV\'s own "Allow access to all files" switch in settings instead of a list of apps, tells you when that page can\'t be opened, and shows the list again as soon as you come back; and the picker screen itself is now sized for the TV instead of phone-sized. Nothing else changes.',
			'about.changelog2368.0' => 'Fixed: tapping Clear logs on the Logs screen no longer wipes the logs straight away — it now asks first, so a stray tap can\'t lose the debug log you were about to send. New: on Android TV, choosing a TiviMate backup file no longer fails when the TV has no file picker — the app now shows its own list of backup files from Downloads and attached storage instead, and picking one imports exactly as before. Also new: the TV guide now loads your favourite channels\' listings first, so favourite rows fill in before the rest; pressing BACK while the guide is showing another time jumps back to now first instead of leaving the guide; and the guide\'s preview now shows a picture on streams whose picture format the TV rejects, instead of staying black with sound. The guide is also bigger and easier to read on the TV: taller rows, bigger header, programme and channel text, a wider channel column and a narrower groups column, and the Compact, Standard and Large sizes now reach the header, channel names and columns too. Also new in the guide: it slides in from the right when you open it and out to the left when you go fullscreen; rows show \'No information\' straight away instead of sitting blank while their listings load; the long-OK menu and programme menu now offer Watch from start for programmes that have already started on a catch-up channel; there is a new Channel programmes view that lists a channel\'s programmes day by day with a date column on the right; and the programme playing now no longer shows in bold. Nothing else changes.',
			'about.changelog2367.0' => 'Fixed: importing your TiviMate favourites no longer fails straight away with "Couldn\'t open that file." — the backup is now read on a background thread in a way that doesn\'t trip over the import screen itself, which was what made every import fail before the file was even looked at. A good backup now opens to its list of sources as it should. Nothing else changes.',
			'about.changelog2366.0' => 'Fixed: importing your TiviMate favourites no longer fails with just "Couldn\'t open that file." when the backup can\'t be read — the app now says what went wrong instead. If it can\'t reach the file where it sits, it tells you to move it to the Downloads folder and pick it again; a backup whose channel list is stored in an older form, or whose file inside can\'t be opened, now gets its own plain message too. The file is also read straight from the picker now, so it works even when the picker can\'t hand over a file path. And if anything still goes wrong, the debug log records what happened instead of staying silent. Nothing else changes.',
			'about.changelog2365.0' => 'New: you can now import your TiviMate favourites from a TiviMate backup file (.tmb) — pick the file, pick which of your TiviMate lists to take favourites from, and the app matches each favourite to the same channel on your connected service and adds it to your PlenTV favourites, telling you about any it could not match instead of guessing. Your TiviMate login inside the file is never saved or sent anywhere, and the unlocked backup is deleted straight after the import. Also new: the Live TV settings now have their own cable-box-guide section holding the beta switch, a Compact, Standard or Large guide size that applies straight away while the preview keeps playing, and the Default tab choice, which moved there from the main Live TV options. Also fixed: the TV guide now fills in its programme listings while the preview is playing instead of waiting for it to stop — it warms up from your saved listings when it opens and fetches the rows you scroll to first — and pressing BACK now leaves the guide search box and Assign EPG instead of getting stuck there. The mini player also waits for the decoder to be ready before it starts a channel, retries on a fresh player if the picture format is rejected, and its Retry and Watch in full screen buttons can now be reached with the remote. Nothing else changes, and the beta is still off unless you turn it on.',
			'about.changelog2364.0' => 'New: if the app dies while starting on a Fire TV Stick, the next debug log can now say which step it died on — the app marks each step after it loads your saved details, gives each step a time limit instead of hanging, and writes down crashes in its own Android code that used to leave no record at all. This update does not fix the Fire Stick launch crash itself; it makes the next crash explain itself. The Fire TV app tile also shows a bigger, brighter TV mark that fills the tile. Also new: bare network rows in the guide (ABC, FOX, NBC, CBS and the rest) now fill themselves in from the national feed automatically — the app picks the feed entry with a full evening of programmes instead of one town\'s local station, and keeps the pick until you change it. And the app now quietly watches itself for lag and freezes: it notes what it was doing when the guide, search, programme listings, preview or Assign EPG got stuck, keeps the previous run\'s notes when it restarts, and the debug log now says plainly when no crash trace was saved instead of leaving that part blank. Also fixed: opening Assign EPG on a channel no longer freezes the app — the list of matching guide entries is now worked out once and off the screen\'s own thread instead of being re-scored over and over inside the sort, and typing in the picker no longer re-checks every entry per keystroke. Searching in the beta guide stays responsive when you hold Down — the results are worked out once per search instead of re-scanning the whole channel list on every press — and pressing arrows while a pop-up is open no longer moves the guide underneath it. When the guide opens and a lot of programme listings arrive at once, they now land together in one update instead of one by one, so the guide settles instead of stuttering. Nothing about how the app feels or looks changes, and the beta is still off unless you turn it on.',
			'about.changelog2363.0' => 'Fixed: the live TV guides stop re-loading the programme listings every time you come back to them — leaving Live TV and coming back, or going fullscreen and back, no longer makes the listings fill in row by row again. The guides also stop fetching listings for channels you can\'t see while you\'re on another tab, and a row that already shows programmes no longer flashes empty when its listings refresh. The search box in the beta guide is also fixed: it no longer lets the guide show through while you search, and moving down through the results scrolls the list so the highlighted channel stays in view. Nothing else changes, and the beta is still off unless you turn it on.',
			'about.changelog2362.0' => 'Fixed: the Search channels button in the beta guide opens a search box that now takes the remote when it opens, so you can actually type and search — before, it sat on top doing nothing while the remote still moved the guide underneath. Leaving Live TV now closes any open pop-up instead of leaving it sitting over the guide when you come back. Nothing else changes, and the beta is still off unless you turn it on.',
			'about.changelog2361.0' => 'New: the beta cable-box guide is more polished — the preview window shows the picture now instead of sitting black with sound only, and going fullscreen from the guide cuts straight to the picture without the black loading screen, coming back to a playing preview. The programme text is bigger, closer to a regular TV guide. The long-press menu no longer jumps to Settings by mistake, and going back or left from the channel groups takes you to the main side menu like it should — the groups list also scrolls to follow you now, and there is a Search channels button at the top of the groups panel. Nothing else changes, and the beta is still off unless you turn it on.',
			'about.changelog2360.0' => 'New: Search moved to the top of the TV sidebar, above Home — it is the first thing on the rail now, so it is one press up from Home. Home is still the screen the app opens on, and everything else in the sidebar stays exactly where it was.',
			'about.changelog2359.0' => 'New: the beta cable-box guide is now much closer to a regular TV guide — the channel groups slide in smoothly instead of popping, the programme details are bigger with a progress dash showing how much is left, rows are tighter with bigger channel logos, and the preview sits where it should. A channel that fails to play now says why (like a 403 from the panel) and lets you watch it fullscreen anyway instead of retrying forever, and a channel with no guide data shows \'No information\' blocks instead of blank space. The Menu key now opens guide options (Manage groups), holding Left moves back through programmes, the F key favourites a channel, and the long-press menu has Assign EPG at the top plus Open in external player and Settings. Nothing else changes, and the beta is still off unless you turn it on.',
			'about.changelog2358.0' => 'New: when the TV freezes and the app is killed for not answering the remote, the next debug log now says what the app was doing when it froze — the log carries the frozen step\'s own record (which thread was stuck and which one was holding the lock it waited on), what the app was last doing, and the one-line note the app left for itself. The log is also laid out so its summary survives even when the log is long. Nothing about the freeze itself changes in this update — this only collects the evidence, so the next freeze can be fixed for real.',
			'about.changelog2356.0' => 'New: the \'Cable box guide (beta)\' switch moved — it now lives in Settings → Live TV, alongside the live TV source switches and the Default tab choice, instead of under Settings → Advanced. Nothing else changes: the beta guide itself works exactly as before, and the switch is still off unless you turn it on.',
			'about.changelog2355.0' => 'New: a beta cable-box style guide for Live TV, in Settings → Advanced — turn on \'Cable box guide (beta)\' and the Live TV tab looks like a regular TV guide, with the channel groups sliding in from the left, a small preview window in the corner, and the programme details next to it. The usual guide is still there when the beta is off, and nothing else changes.',
			'about.changelog2354.0' => 'Fixed: removing a TV service no longer leaves the screen dead for seconds — clearing its search rows now runs in the background instead of on the screen\'s own thread, and while it works the screen shows what is being cleared, step by step. Removing a service also now writes how long each step took to the debug log, so the next slow removal names the slow step instead of going silent. Also fixed: the red \'refused access\' banner no longer stays up after the panel answers again — once a check proves the panel is answering, the banner clears right away.',
			'about.changelog2353.0' => 'New: signing in to a TV service you already added now asks whether to update that connection instead of adding a second copy of it. Each TV service in IPTV settings now has its own Remove button underneath it, showing when it was added, so two services with the same name can be told apart and just one removed; removing a service from a profile now really removes it everywhere once no profile is using it any more. A TV service no longer shows up as a person in the Accounts menu, and the extra \'trex\' profile that came with it is gone — the service itself, its channels, guide, favourites and settings are all still there. If the app crashes several times, the emergency log screen now has a button to send the log straight to us. And tapping Show more on a home-page category no longer freezes the TV — the list now loads a page at a time instead of all at once',
			'about.changelog2352.0' => 'Faster all round: opening a movie or series category now shows the first titles straight away instead of loading the whole category first; the first catalog sync is quicker — it no longer downloads everything twice if you tap refresh while it is still running, and the guide can use fresh live channels before the whole sync finishes; long-pressing a movie or series now opens its menu straight away, with the category filling in a moment later; and a stream that stalls now tells you it has stalled and tries reconnecting on its own instead of sitting on a frozen picture',
			'about.changelog2351.0' => 'New: long-pressing a movie or series from IPTV now shows the category it belongs to — for example NF — instead of File Info, which never worked for a stream. Tapping it turns that whole category off, so its movies and series stop showing up; turn it back on in IPTV settings. Categories that never showed up in the whole-groups list can now be turned off this way too',
			'about.changelog2350.0' => 'Fixed: turning a whole group of channels off no longer freezes the app — the TV guide list is now rebuilt in the background instead of on the screen\'s own thread, so the remote keeps answering while it works; the same fix covers Reload TV details. Turned-off categories now sit at the bottom of their list, in alphabetical order, with the ones still on at the top. The download dialog now shows a real progress bar with how much has arrived and how fast it is coming, and the Update now dialog now shows live progress while the guide downloads in the background, plus how many of your channels matched. The guide settings screen now also shows how many channels and programmes the loaded guide holds',
			'about.changelog2349.0' => 'Fixed: on a Meta Quest headset the 2D panel window now stays the size you drag it to — the app no longer snaps it back to the size it had before when the panel comes back into focus. The panel still reopens at the size you left it. The 3D movie screen is unchanged: its size, distance, curvature and depth are still set from the 3D sheet',
			'about.changelog2348.0' => 'Cleanup and Quest 3D fixes: error messages are now consistent wherever something fails to load, a pop-out player attempt that fails now shows you a message instead of failing silently, and a handful of small fixes behind the scenes. On a Meta Quest headset the 3D depth slider now really changes the depth, and 3D detection now also reads the video file\'s own stereo mode, so a 3D file with no tag in its filename is still recognised as 3D. Signing in and the first checks also now wait for the VPN tunnel to finish starting instead of going out direct while it is still coming up',
			'about.changelog2347.0' => 'New: on a Meta Quest headset, 3D movies (side-by-side and over-under, half and full) now play in real 3D — one picture per eye — on a screen floating over the real room, with a brightness slider for the room and the full set of 3D settings. The app still opens as a 2D panel you can launch while a game is running, like YouTube. VR180 and VR360 videos play wrapped around you, and the VR player has hand tracking, a controls panel over the movie, screen presets, subtitle depth, playback speed, chapters and a sleep timer. On phones and TVs nothing changes — 3D files still play flat, showing both eyes, so you can tell it is a 3D file',
			'about.changelog2346.0' => 'Fixed: signing in now waits for the VPN tunnel to finish starting instead of going out direct while it is still coming up; the background catalog sync no longer runs direct on a schedule while the VPN is on — it waits for the next foreground sync, which rides the tunnel; and the M3U playlist check, the M3U health check, the guide-source check and the live-channel check now all go through the tunnel too',
			'about.changelog2345.0' => 'Fixed: signing in to an Xtream connection now goes through the VPN tunnel when it is on, so a TV that could not log in while the tunnel was up can sign in now; and the sign-in attempt is now written to the debug log, so a failed login shows up there instead of failing silently',
			'about.changelog2344.0' => 'New: on phones the Live TV categories are now a menu beside Guide instead of a row of chips, Favourites has its own button to the left of Guide, and Settings → Live TV has a Default tab choice so Live TV can open on Favourites; the six network settings (MPEG-TS, Prefer IPv4, VPN, tunnel and MASQUE transport, Reset) now live only on the Super Spoof page instead of in Advanced too; and long-pressing a title in Explore and tapping Search this title now opens Search and runs it — it did nothing before',
			'about.changelog2342.0' => 'New: all the Super Spoof settings moved to their own page — Settings → Advanced → Super Spoof opens it, with the master switch on top and the name, network stack and extra headers underneath it. Nothing about what they do changed',
			'about.changelog2341.0' => 'New: the player now opens IPTV streams through the in-app tunnel instead of straight from the panel — that\'s why shows still showed 403 even when the tunnel was connected. Note: this covers http:// streams only; the bundled player can\'t use the proxy for https:// streams, so those still go direct',
			'about.changelog2340.0' => 'New: the tunnel now connects over MASQUE (WARP over port 443) instead of WireGuard (UDP 2408) — your home Wi-Fi blocks UDP 2408, which is why the tunnel started but never carried any traffic. MASQUE uses the same port as normal web traffic, so it gets through. You can switch back to WireGuard on the Super Spoof page (Settings → Advanced → Super Spoof), under Tunnel transport, and pick how MASQUE connects (Auto, H3 or H2) right below it',
			'about.changelog2339.0' => 'Fixed: the tunnel wouldn\'t start at all — its log file pointed at a folder that didn\'t exist, because the app and the tunnel named two different folders. The app now makes the folder before starting, and if it ever can\'t, it starts without the log file instead of failing. Also fixed the tunnel\'s address, which had the port number stuck on it so it could never resolve, and the address check, which made the same mistake and wrongly said it doesn\'t resolve',
			'about.changelog2338.0' => 'Fixed: the VPN tunnel started but couldn\'t reach anything — it couldn\'t look up Cloudflare\'s address, because the app gave it no DNS of its own and the phone\'s DNS feed was switched off. The tunnel now uses its own DNS (1.1.1.1) to find Cloudflare, logs what it finds, and the startup check waits a few seconds instead of deciding instantly. Also added a Reset WARP registration button in Settings under Advanced, in case the sign-up itself ever needs a fresh start',
			'about.changelog2337.0' => 'Fixed: turning on VPN (WARP) showed the tunnel as on but nothing loaded — the setup sent a blank account ID, so Cloudflare ignored the connection. The app now sends the ID from your sign-up, waits for the tunnel before the first provider check, and tests that the tunnel really carries traffic after it starts',
			'about.changelog2336.0' => 'Fixed: turning on VPN (WARP) still failed to start — the tunnel setup told the engine to watch the network with a placeholder that always fails; it now runs without the watcher, and the tunnel starts',
			'about.changelog2335.0' => 'Fixed: turning on VPN (WARP) failed to start — the tunnel setup sent the addresses without their network sizes, so the tunnel engine refused them; they now go out with their sizes, and the tunnel starts',
			'about.changelog2334.0' => 'New: Settings → Advanced has a “VPN (WARP)” switch — the app can route its own provider requests through Cloudflare\'s free WARP network, so they come from a different address. Off by default; nothing changes unless you turn it on',
			'about.changelog2334.1' => 'New: turning the VPN on first shows Cloudflare\'s terms — the app only signs up for a free WARP account after you accept them, and the switch stays off until the sign-up works',
			'about.changelog2334.2' => 'Fixed: while the VPN is on, provider requests (catalog, streams, and artwork from the provider) go through it — and if the tunnel drops, they stop instead of going out directly',
			'about.changelog2333.0' => 'New: all the spoofing now lives in one place — Settings → Advanced → Super Spoof. The name, the network stack and the extra headers are separate switches under it, so you can change one without touching the others',
			'about.changelog2333.1' => 'Fixed: the Super Spoof name list now has Custom too, like the main User-Agent list — the custom name you type is the same one in both places, so nothing gets lost',
			'about.changelog2333.2' => 'New: Super Spoof has a “Platform (Android)” transport choice — the provider requests go out over Android\'s own built-in connection, the same one other TV players use, instead of the app\'s own or Chrome\'s. It only runs while Super Spoof is on, and it falls back to today\'s requests if it can\'t start',
			'about.changelog2333.3' => 'Fixed: the spoof headers now also send the same keep-alive line other players send, so the requests match them header for header',
			'about.changelog2332.0' => 'Fixed: with Super Spoof on (Settings → Advanced), the app\'s provider requests now ride Chrome\'s network stack instead of Dart\'s own — the same fingerprint a normal Android player sends',
			'about.changelog2332.1' => 'Fixed: the app now says in the log which network stack its provider requests use, so you can see whether Chrome\'s stack or Dart\'s is in use',
			'about.changelog2332.2' => 'Fixed: if Chrome\'s stack can\'t start on a device, the app falls back to today\'s requests instead of failing',
			'about.changelog2332.3' => 'Added: Settings → Advanced has a “Prefer IPv4” switch — provider requests connect over IPv4 only, like the Fire Stick, for Wi-Fi networks that refuse the phone\'s IPv6 connection. Off by default',
			'about.changelog2332.4' => 'Fixed: Retry works again after a refusal — tapping Retry on a refused show, or Test on the Connection refusals screen, sends one real test with your current settings instead of waiting out the hold',
			'about.changelog2331.0' => 'Fixed: the app now talks to your provider the way an ordinary Android player does — a real player name instead of a bare “VLC” — so Wi-Fi networks that tell the app apart from a player stop refusing it',
			'about.changelog2331.1' => 'New: Settings → Advanced has a “Request live TV as MPEG-TS” switch — live channels come as .ts streams like other TV apps instead of HLS playlists. Off by default; try it if live TV still gets refused on your Wi-Fi',
			'about.changelog2331.2' => 'Fixed: the player now checks its user-agent actually landed, and says so in the log when it didn\'t',
			'about.changelog2331.3' => 'Fixed: opening Movies or TV shows with no saved catalogue no longer fires a burst of requests at once — the load is paced, and it stops if the provider refuses',
			'about.changelog2331.4' => 'Fixed: a background catalogue sync that gets refused is never retried',
			'about.changelog2330.0' => 'New: the catalog refresh keeps going when you lock the phone or switch to another app, and no longer says “failed” just because the screen went off — come back to a loaded catalog',
			'about.changelog2330.1' => 'Fixed: the catalog refresh now shows how much has downloaded while it runs, and each section (live, then movies, then series) appears as soon as it lands',
			'about.changelog2330.2' => 'Fixed: a movie page opens right away and fills in its details as they arrive, instead of making you wait for them first',
			'about.changelog2330.3' => 'Fixed: Continue Watching and Favourites now load promptly instead of waiting on each row in turn',
			'about.changelog2330.4' => 'Fixed: episode cards now fall back to the show’s poster when the episode still can’t be shown, including shows you were already watching',
			'about.changelog2330.5' => 'Fixed: star scores of 0 no longer show as “★ 0” — a missing score simply shows nothing',
			'about.changelog2330.6' => 'Fixed: movie details (score, country, runtime) now come from the full movie information, and the runtime shown is the one the player actually measured',
			'about.changelog2330.7' => 'Fixed: TV show pages now use the full set of backdrop art your service sends',
			'about.changelog2330.8' => 'Fixed: finished downloads no longer leave invisible files behind in Downloads, and a download that ends up empty no longer stays hidden',
			'about.changelog2330.9' => 'Fixed: starting a video now frees the browsing catalogues from memory first, so playback has more room — the TV guide stays loaded',
			'about.changelog2330.10' => 'Fixed: “Last updated” for the TV guide only changes when a real guide actually arrives, not when an empty refresh runs',
			'about.changelog2330.11' => 'New: Super Spoof in Settings → Advanced — makes the app look like a generic player to your provider, for Wi-Fi networks that block the app\'s own requests. Off by default; turn it on if a load keeps getting refused',
			'about.changelog2326.0' => 'Removed: Trakt, Simkl, MyAnimeList and AniList are gone — the app no longer signs in to them or sends them your watch progress. MDBList stays, so Rotten Tomatoes, IMDb, TMDB, Metacritic and Letterboxd scores still show',
			'about.changelog2326.1' => 'Removed: the anime title mappings are gone — the app no longer downloads anything from the creator\'s servers, and AniList and MyAnimeList entries no longer get extra IDs from that file',
			'about.changelog2326.2' => 'Fixed: Downloads now loads its details in one place instead of two, so fixes to the list can\'t drift apart again',
			'about.changelog2326.3' => 'Fixed: opening Downloads no longer starts the same details refresh twice at once',
			'about.changelog2326.4' => 'New: About → What\'s new now lists every release up to this one instead of stopping at 1.4.5',
			'about.changelog2326.5' => 'Fixed: looking up a series in a big list is now instant instead of scanning every show each time',
			'about.changelog2326.6' => 'Cleanup: removed leftover code, unused settings text and outdated comments from the 2.26.0 update',
			'about.changelog2325.0' => 'Fixed: downloaded TV episodes and movies from IPTV now stay listed in Downloads after you restart the app — they used to vanish from the list even though the file was still on your phone',
			'about.changelog2325.1' => 'Fixed: opening Downloads now fills in any missing episode details once your TV service is connected',
			'about.changelog2325.2' => 'New: the app now saves each download\'s show, season and episode details together with the download, so the list works even when your TV service can\'t be reached',
			'about.changelog2325.3' => 'Fixed: if a download\'s details were never saved, the app now rebuilds them from the file on your phone instead of showing an empty list',
			'about.changelog2325.4' => 'Fixed: a rebuilt listing is replaced with the proper details from your TV service as soon as they\'re available',
			'about.changelog2325.5' => 'Fixed: deleting a download now also clears its saved details, so nothing stale is left behind',
			'about.changelog2324.0' => 'Fixed: a download that times out partway now picks up where it left off instead of starting again from 0% — the half-downloaded file is no longer deleted when the run times out',
			'about.changelog2324.1' => 'Fixed: when a download run times out it now pauses and carries on from the same spot instead of failing and starting over',
			'about.changelog2324.2' => 'New: Settings → IPTV now has a download run timeout — 2, 3, 4, 6 or 9 minutes, 2 by default',
			'about.changelog2324.3' => 'Fixed: the pause message no longer blames the server when a download restarts from the beginning — it says what actually happened',
			'about.changelog2324.4' => 'Fixed: the debug log now records why a download is waiting to retry, instead of always saying "no exception"',
			'about.changelog2324.5' => 'Fixed: a download\'s place is now remembered even if the app is closed before it retries',
			'about.changelog2323.0' => 'Updated: the app is now built on the latest Plezy release, with a newer video engine under the hood',
			'about.changelog2323.1' => 'New: libraries now have a Genres tab for movies and shows, so you can browse by genre',
			'about.changelog2323.2' => 'New: if you leave a video paused and come back later, the app now asks which profile to continue with instead of resuming silently',
			'about.changelog2323.3' => 'New: shuffle now works on Plex and Jellyfin libraries',
			'about.changelog2323.4' => 'New: when a server refuses a video, the app now offers to play a converted version instead of just failing',
			'about.changelog2323.5' => 'Fixed: pictures and posters now load with fewer repeated downloads, so browsing a big library is smoother',
			'about.changelog2322.0' => 'Fixed: downloaded episodes now group under their show name and season in Downloads, instead of each episode showing up as its own show',
			'about.changelog2322.1' => 'Fixed: episodes you already downloaded now show under the right show and season without having to download them again',
			'about.changelog2322.2' => 'Fixed: a download the system stops partway now picks up where it left off instead of starting again from 0%',
			'about.changelog2322.3' => 'Fixed: a download that restarts from 0% once now pauses and tells you why, instead of looping back to 0% again and again',
			'about.changelog2322.4' => 'New: downloads are now less likely to be stopped by the system in the middle of a transfer',
			'about.changelog2322.5' => 'New: the debug log now records when the system stops a download and whether it resumes or starts over',
			'about.changelog2321.0' => 'New: the profile picture now sits in the bottom bar, on the far right — tap it for your profiles, Downloads and settings',
			'about.changelog2321.1' => 'New: Downloads moved out of the bottom bar and into the profile menu',
			'about.changelog2321.2' => 'New: Search moved to the far left of the bottom bar, before Home — Home is still the screen you land on when the app opens',
			'about.changelog2321.3' => 'Fixed: restarting the app no longer re-downloads the whole TV guide every time — the app now recognises the channel list it already has instead of thinking it changed on every launch',
			'about.changelog2321.4' => 'New: opening the app no longer starts a guide download when the saved guide is still fresh — it refreshes once a day around 04:00, when the channel list really changes, or when you tap Reload',
			'about.changelog2321.5' => 'Fixed: a memory warning on a powerful phone no longer throws the guide out of memory right after it loaded — it only drops the guide when the phone is genuinely short on memory',
			'about.changelog2320.0' => 'Fixed: a download that gets cut off now picks up where it left off instead of starting over from 0% — the app keeps the part it already downloaded and resumes it',
			'about.changelog2320.1' => 'Fixed: if a download can\'t resume because the panel won\'t allow it, it now pauses with the reason shown instead of silently starting over again and again',
			'about.changelog2320.2' => 'Fixed: reassigning a channel\'s guide now refreshes that row straight away — you no longer have to close and reopen the guide to see the new programmes',
			'about.changelog2320.3' => 'Fixed: Reload now keeps showing the guide you already have while the new one downloads in the background, instead of emptying the guide for a minute',
			'about.changelog2320.4' => 'New: a setting under Settings, IPTV lets you choose whether downloads keep running while you watch something, or pause until you stop watching — downloads keep running by default',
			'about.changelog2320.5' => 'Fixed: the Downloads screen now shows the real progress of a show\'s episode while it downloads, instead of saying nothing is queued',
			'about.changelog2319.0' => 'Fixed: once the panel refuses access, the app now stops asking it again for five minutes instead of retrying for minutes on end — retrying during a block can stretch it out',
			'about.changelog2319.1' => 'Fixed: the guide now spaces out its channel requests so it stays under the panel\'s flood limit instead of firing them all at once',
			'about.changelog2319.2' => 'New: when the guide can\'t reach the panel it now shows the last guide it downloaded, with the date it was last updated, instead of empty rows',
			'about.changelog2319.3' => 'New: the access-denied banner now has a button that opens Connection refusals, so you can see exactly what the panel said',
			'about.changelog2319.4' => 'Fixed: the Retry buttons on a refused connection no longer re-fire the same refused request — they say the connection is refused instead',
			'about.changelog2319.5' => 'New: the debug log now records whether the phone reaches the panel over IPv4 or IPv6, so the next export can tell them apart',
			'about.changelog2319.6' => 'Fixed: the video player now sends the same name as the rest of the app on every request, instead of sometimes sending its own',
			'about.changelog2318.0' => 'Fixed: once the guide guesses which local station fills a bare channel row, the app now remembers that pick instead of guessing again every time you open the guide — the same rows show the same programmes on every load. Assign still overrides it by hand',
			'about.changelog2317.0' => 'Faster: the guide no longer rebuilds its channel indexes every time you scroll — moving through the guide is now quick instead of taking seconds per screen',
			'about.changelog2317.1' => 'Fixed: loading the channel, movie and series lists for the first time no longer holds each whole list in memory at once, so a fresh install is much less likely to run out of memory on a TV',
			'about.changelog2317.2' => 'Fixed: the weekly catalog refresh now reads the lists one row at a time instead of all at once, cutting its biggest memory spike',
			'about.changelog2317.3' => 'New: when a video starts playing on a low-memory TV, the app now drops the browsing lists and posters it does not need until you come back, freeing room for playback',
			'about.changelog2317.4' => 'New: the debug log now records memory at each startup step on its own, so the next TV export shows exactly which step owns the startup peak',
			'about.changelog2316.0' => 'Fixed: the four bare FOX, NBC, CBS and PBS rows now fill from a local affiliate\'s guide — the guess now recognises affiliate names shaped like a callsign and city, not just a channel number',
			'about.changelog2316.1' => 'Fixed: the US guide preset now adds cleanly — a big guide file is no longer rejected part-way through its description — and a guide with one broken programme still loads the good ones around it',
			'about.changelog2316.2' => 'Fixed: the Assign guide list now puts the closest matches on top — your channel\'s own affiliate first, then other US affiliates, with other countries at the bottom',
			'about.changelog2315.0' => 'New: channels with no guide ID now fill from the closest US affiliate when the guide has one — FOX, NBC, CBS and PBS rows fill with an affiliate\'s guide. The Reload report counts these separately as \'affiliate guess\', so a guessed row is never shown as a certain match',
			'about.changelog2315.1' => 'Fixed: the debug log and the channel details now name an affiliate guess as a guess, and you can keep a guessed guide for a channel from its details',
			'about.changelog2314.0' => 'New: EPG sources can now be a .xml.gz file — the guide the US preset uses is compressed, and it used to be rejected',
			'about.changelog2314.1' => 'New: a one-tap \'US guide (epgshare01)\' in EPG sources. It fills US cable and sports rows the provider guide misses. It does not carry the national FOX, NBC, CBS or PBS feeds, so those four rows stay empty — no guide we could verify carries them',
			'about.changelog2314.2' => 'Fixed: the debug log now says when a guide row was served from the saved guide, so a log can tell that apart from a row that was never fetched',
			'about.changelog2313.0' => 'Fixed: the \'Check M3U guide IDs\' button no longer gives up after 150 seconds — it shows live progress, keeps going while the playlist downloads, and picks up where it stopped after a stall',
			'about.changelog2313.1' => 'Fixed: applying the guide IDs from the playlist no longer overwrites a guide ID you assigned by hand',
			'about.changelog2313.2' => 'The Reload report now says plainly how many channels matched from the provider feed, and what the short guide showed — or that the guide was never opened',
			'about.changelog2313.3' => 'Fixed: a guide row that was blank and then gains a guide ID now fills in without leaving and reopening the guide',
			'about.changelog2312.0' => 'Fixed: the \'Check M3U guide IDs\' button no longer fails on the big playlist — it reads the playlist in pieces, skips turned-off categories, and can now apply the guide IDs it finds',
			'about.changelog2312.1' => 'Fixed: a channel whose name matches more than one guide channel now picks the first one instead of staying blank',
			'about.changelog2312.2' => 'Fixed: guide rows that loaded empty are now retried, so they can fill in instead of staying blank',
			'about.changelog2312.3' => 'New: search in \'Channels without guide\' — type a channel name to jump straight to it, and the Assign list now puts the best-matching guide channels first',
			'about.changelog2311.0' => 'Fixed: signing in to Plex no longer hides your IPTV channels — they stay visible under every profile',
			'about.changelog2311.1' => 'Fixed: Log out now says it deletes everything in the app before you confirm — and you can sign out of just one Plex account instead',
			'about.changelog2311.2' => 'Fixed: a Plex profile that asks for a PIN no longer blanks your libraries when the app checks it in the background',
			'about.changelog2311.3' => 'Fixed: after restoring a backup, the app now picks up the restored profile straight away, and its channels load on their own',
			'about.changelog2310.0' => 'Fixed: after a Reload, the guide could download its big guide file three times — it now downloads it once',
			'about.changelog2310.1' => 'Fixed: rows left blank because you switched apps while they were loading now refill when you come back, without downloading again',
			'about.changelog2310.2' => 'Fixed: switching away and back no longer drops the guide you just loaded, on phones and tablets with plenty of memory',
			'about.changelog2310.3' => 'The guide now fills in a few more channels whose names carry a language tag instead of a country — the Reload total moves only a little',
			'about.changelog2310.4' => 'The Reload count still won\'t jump: the guide file only covers about 5,700 channels, so most rows fill in as you scroll to them',
			'about.changelog2309.0' => 'This build installs as a new app next to the old one — back up everything on the old app first, then restore it here',
			'about.changelog2309.1' => 'Signing in to MyAnimeList and AniList now goes straight to each service, instead of through the app maker\'s server',
			'about.changelog2309.2' => 'The TV app and the Linux app now show the app\'s name everywhere',
			'about.changelog2308.0' => 'Fixed: the TV guide could lose its saved copy when the app cleared its guide data at the same moment it was saving it — the guide now saves reliably and doesn\'t need to download again',
			'about.changelog2308.1' => 'Fixed: the guide stopped asking the TV service for the same channel\'s listings over and over when you scroll — one request per channel, with a short pause after an interrupted one',
			'about.changelog2308.2' => 'Fixed: some videos showed a black or frozen picture on the first play because the phone\'s video hardware rejected the picture format — the app now remembers and starts those videos the way that works',
			'about.changelog2308.3' => 'Fixed: the channel-list check could show a confusing technical message when the connection timed out — it now says plainly that the connection timed out',
			'about.changelog2308.4' => 'The emergency debug log now records what the app was doing when it freezes, and which exit ended the last session, so the next log actually answers those questions',
			'about.changelog2308.5' => 'The TV guide now fills in channels it used to leave blank — including UK Sky Sports channels, which were being blocked by mistake',
			'about.changelog2308.6' => 'The guide now tries more than one place for each channel\'s programmes, so if one source fails the next one picks it up instead of leaving the row empty',
			'about.changelog2308.7' => 'You can now see, for any channel, which source its guide data came from',
			'about.changelog2308.8' => 'The app now checks whether the other kind of playlist (M3U) carries guide IDs the main login doesn\'t, and uses them if it does',
			'about.changelog2308.9' => 'You can now back up everything — all settings, connections, favourites and guide data — to one file, and restore it on a fresh install',
			'about.changelog2308.10' => 'Sending a debug log now goes to our GitHub repo as an issue, instead of the app maker\'s server. Your log is cleaned of names, addresses and passwords on your device before it is sent.',
			'about.changelog2308.11' => 'The crash reporter, the poster upload and the donation link are gone, so they no longer send anything to the app maker\'s servers.',
			'about.changelog2307.0' => 'The update screen now shows the version, the device type and the download size under the Download button, so you can see what you are about to download',
			'about.changelog2307.1' => 'If an update has no build for your device, the app now says so plainly instead of offering a download that cannot install',
			'about.changelog2307.2' => 'On a TV, saving the debug log now puts it in Downloads where you can find it, instead of a hidden app folder',
			'about.changelog2306.0' => 'The guide now opens with programmes already on its rows: after a reload the app puts the rows you were looking at into the guide before you scroll',
			'about.changelog2306.1' => 'Scrolling the guide no longer re-reads the whole guide file for every row — the guide is now stored as a quick lookup, so rows fill in fast',
			'about.changelog2306.2' => 'When the quick guide has a programme with no name, the row now fills it in from the provider guide instead of leaving it blank',
			'about.changelog2306.3' => 'The reload report now says how many of the rows on screen already have programmes, instead of counting the first rows in the list',
			'about.changelog2306.4' => 'Rows that mix the quick guide with the provider guide now say Mixed, so you can tell where each programme came from',
			'about.changelog2303.0' => 'Checking the M3U guide IDs no longer fails when the playlist is slow to download, and if it does fail it now says so in plain words instead of showing a technical error',
			'about.changelog2303.1' => 'The Reload report now says how many sampled guide rows had simply never been opened yet, instead of making it look like there was no guide data at all',
			'about.changelog2303.2' => 'The Reload report no longer runs off the bottom of the screen — it scrolls',
			'about.changelog2303.3' => 'The downloaded guide is now saved to the device reliably, so the next start reads it from there instead of downloading it again',
			'about.changelog2303.4' => 'Live TV scrolling is smoother: a guide row that loads now updates just that row instead of rebuilding the whole guide, and the guide no longer re-sorts all its channels on every update',
			'about.changelog2303.5' => 'One mistyped field in the provider\'s lists can no longer wipe out a whole category of channels, movies or guide listings',
			'about.changelog2303.6' => 'Starting playback, opening the channels-without-a-guide list, or checking a favourite now shows a plain message when the provider cannot be reached on a fresh install, instead of failing',
			'about.changelog2302.0' => 'On a TV, the Export, Upload, Copy and Clear rows on the Logs screen can now be reached with the remote — press Down from the top of the screen to move through them, and the arrows still scroll the log text when you are reading it',
			'about.changelog2302.1' => 'Movies and series now download straight to a file instead of being held in memory all at once, so the home screen no longer runs out of memory and crashes on a low-memory TV',
			'about.changelog2302.2' => 'If the movie or series download is slow, the home screen now shows the last saved movies and series instead of an empty screen — and a finished download is saved on the device, so the next start reads it from there',
			'about.changelog2302.3' => 'If the app crashes three times, for any reason and not just while starting, it now opens the emergency debug log saver so you can save the log — the saver now says the app crashed instead of saying it failed to start',
			'about.changelog2297.0' => 'Browsing movies, series and the TV guide now reads pages from the saved catalog on your device, instead of holding the whole catalog in memory',
			'about.changelog2297.1' => 'The guide, the movie and series lists, and the category counts all show the same channels and movies as before',
			'about.changelog2297.2' => 'Reloading the TV details still shows the fresh channels right away, and the saved catalog catches up behind it',
			'about.changelog2297.3' => 'If the saved catalog is not ready yet, everything still works the old way from the downloaded lists',
			'about.changelog2296.0' => 'Refreshing the catalog now uses less memory: each list is downloaded straight to a file and read once, instead of being held in memory and read three times',
			'about.changelog2296.1' => 'The refresh still keeps the same safety checks — a partial or empty list keeps your old channels and movies instead of wiping them',
			'about.changelog2296.2' => 'Hidden categories still stay out of search and the saved catalog, and showing one again still needs a refresh',
			'about.changelog2296.3' => 'The scheduled background refresh uses the same lighter path',
			'about.title' => 'About',
			'about.openSourceLicenses' => 'Open Source Licenses',
			'about.versionLabel' => ({required Object version}) => 'Version ${version}',
			'about.appDescription' => 'A beautiful Plex, Jellyfin, and Emby client for Flutter',
			'about.viewLicensesDescription' => 'View licenses of third-party libraries',
			'about.changelogTitle' => 'What\'s new',
			'about.changelog2271.0' => 'A dead channel no longer holds the spinner for 30 seconds — live TV gives up after 10 seconds and tells you, while movies and shows keep the 30 second wait',
			'about.changelog2271.1' => 'Changing channels is faster: the next and previous channels are tuned in the background while the current one plays, so a zap skips the wait — and a channel whose guide already said no fails straight away instead of opening a dead stream',
			'about.changelog2271.2' => 'A stream the provider briefly refuses (too many requests, or a 403 that may just be a busy moment) is now retried once after a short wait before the app gives up — a refusal that sticks still shows the access message, not an offline screen',
			'about.changelog2270.0' => 'Search now reads from a catalog downloaded to your phone instead of asking Trex every time — a search makes no provider requests at all once the catalog is synced, so it is faster and stops looking like a flood of requests',
			'about.changelog2270.1' => 'The catalog syncs once a week by default (change it in Settings → IPTV → Catalog sync interval) or whenever you tap Sync catalog now — and the app no longer re-downloads the whole catalog every time it starts, it opens from the file on your phone',
			'about.changelog2270.2' => 'Settings → IPTV shows how big the IPTV cache is, and the search screen shows when the catalog was last synced',
			'about.changelog2269.0' => 'Live TV, movies and shows now introduce themselves to Trex with the same name as the rest of the app — VLC — instead of showing up nameless, so the provider stops refusing the video while letting the browsing through',
			'about.changelog2269.1' => 'Posters and channel logos use that same name too, so Trex sees one app everywhere, not three',
			'about.changelog2269.2' => 'If Trex still refuses a stream after this update, try a different name in Settings → IPTV → Xtream User-Agent — VLC, IPTVSmartersPro, a browser name, or your own',
			'about.changelog2268.0' => 'Searching no longer disconnects Trex: a slow or busy provider used to flip the app into offline mode mid-search — a bad connection now just waits instead of disconnecting, and it takes three failures in a row before the app calls a server offline',
			'about.changelog2268.1' => 'Search makes far fewer requests to the provider: at most 8 at a time instead of up to 96, and a search that times out — or one you leave — now stops its requests instead of leaving them running in the background',
			'about.changelog2268.2' => 'If Trex does go offline it now reconnects on its own, and if Trex refuses access while no server is online you will see the refusal message instead of the offline screen',
			'about.changelog2267.0' => 'Trex was refusing the app while TiviMate worked — the app sent no name with its requests, so the provider saw an unknown player. It now sends VLC, the name most providers accept',
			'about.changelog2267.1' => 'Settings → IPTV → Xtream User-Agent lets you change that name — VLC, IPTVSmartersPro, a browser name, or your own — without waiting for an update',
			'about.changelog2267.2' => 'If Trex still refuses access after this update, the provider only allows specific names for this account — that one needs the provider to allow it',
			'about.changelog2265.0' => 'Scoped search is fixed: searching inside Trex — Series no longer shows Plex movies — the app was hiding other libraries by name, and a movie with no library attached slipped through both filters',
			'about.changelog2265.1' => 'Series search: when a search comes up empty it now checks the missing categories faster, and a repair that finds missing shows saves them, so the next search does not have to look again',
			'about.changelog2265.2' => 'A half-empty list from the provider can no longer overwrite the good saved list on the phone',
			'about.changelog2265.3' => 'Game of Thrones in Trex series still depends on the provider fixing its series list — it is currently returning only a few hundred shows, and no app can find one it does not list',
			'about.changelog2266.0' => 'Quest: the TV interface stays, and the controller can now drive it — the thumbstick moves through Discover and the rows, and the controller works as a mouse in the player',
			'about.changelog2266.1' => 'Scrolling on Quest now follows the controller, and every menu has a button you can click instead of pulling down',
			'about.changelog2266.2' => 'This update only changes how the app is driven on Quest — nothing else in the app changed',
			'about.changelog2264.0' => 'Series search is fixed for real this time: the app was searching a saved list that was missing whole categories — including the one Game of Thrones sits in — and it trusted that list without a second look. When a search comes up empty it now checks the categories the saved list does not cover',
			'about.changelog2264.1' => 'The first search after this update may take a few seconds — that is the repair running, not a freeze',
			'about.changelog2264.2' => 'Version numbers change with this build: the app is now 1.0.0, built on Plezy 2.25.0. The next updates will be 1.0.1, 1.0.2 and so on, and the in-app updater understands the new numbers',
			'about.changelog2264.3' => 'Settings → IPTV → Last search now shows how many matches your turned-off categories hid, and where each section\'s list came from (saved on the phone, fresh from the provider, or pieced together per category)',
			'about.changelog2263.0' => 'Live TV, Movies and Series sections on the Trex categories screen now collapse, so you can jump to a section faster',
			'about.changelog2263.1' => 'Category initials now turn off every category with those initials, and turning categories off no longer reloads everything',
			'about.changelog2263.2' => 'Series search: “game of thrones” in Trex — Series now finds the show on a cold start, and if matches are hidden by turned-off categories the empty state says so',
			'about.changelog2263.3' => 'Series detail now shows real Season rows with their episodes instead of treating episodes as seasons',
			'about.changelog2263.4' => 'Catch-up: when the provider has no recording for a programme, the mini-player says so plainly and offers Watch live instead of a generic failure',
			'about.changelog2263.5' => 'Mini-player: the black layers covering the video are gone and the video position is sent before playback starts (still unproven on a real phone — Settings → IPTV shows the video position and whether a frame arrived)',
			'about.changelog2263.6' => 'Long-press a channel in the guide for a menu: Hide channel or Add to favourites; hidden channels can be un-hidden in Settings → IPTV',
			'about.changelog2263.7' => 'The guide has a category picker (Live TV categories only, only the ones you left turned on) — it filters the loaded rows, no re-fetch',
			'about.changelog2263.8' => 'Guide programmes now also match by channel name when the provider\'s channel ids don\'t line up, and Settings → IPTV shows how much of the guide has programmes',
			'about.changelog2262.0' => 'Categories now scroll smoothly — the list only builds the rows on screen instead of all 1,200 at once',
			'about.changelog2262.1' => 'Live TV mini-player should show video now: the app finally tells Android where the video goes, so the picture sits in the mini-player instead of hidden behind the guide',
			'about.changelog2262.2' => 'Catch-up now plays from the start of a past programme — the app was asking the provider for the time in a format it does not accept',
			'about.changelog2262.3' => 'When a channel will not start, Settings → IPTV now says why instead of just showing “Could not start the live channel”',
			'about.changelog2261.0' => 'Live TV mini-player should show video now, not just sound — it reveals itself even when the player never reports its first frame',
			'about.changelog2261.1' => 'Settings has a new Mini-player readout that says how the last tune showed its video, for figuring out any black video left',
			'about.changelog2261.2' => 'Turning categories off no longer touches Plex — Plex libraries stay loaded while Trex filters change',
			'about.changelog2261.3' => 'Searching the guide under one source (Trex or HOME PC) now searches that source, and jumping to a result switches source if needed',
			'about.changelog2261.4' => 'Settings → Live TV has a switch per server, so Plex live TV can be turned off while Trex stays on',
			'about.changelog2261.5' => 'Categories are now one screen per connection — every category listed with its count, every switch takes effect straight away',
			'about.changelog2261.6' => 'The Live TV guide now loads from a saved copy of the programme guide, so it opens fast instead of loading forever',
			'about.changelog2261.7' => 'Every IPTV library (Movies, TV/Series) has a Favourites tab — long-press a movie or show to add it',
			'about.changelog2260.0' => 'Turning a country or region off or on now takes effect straight away — before, the lists could take up to two minutes to catch up',
			'about.changelog2260.1' => 'Refreshing playlists or switching a library now updates the lists straight away too',
			'about.changelog2260.2' => 'Settings now shows the last crash the app recorded, so a crash can be figured out from the phone',
			'about.changelog2260.3' => 'If the app closed without shutting down cleanly, Settings says so — even when no crash was recorded',
			'about.changelog2260.4' => 'The “Last search” readout in IPTV settings now shows straight away instead of waiting on the series check',
			'about.changelog2260.5' => 'Fixed the Discover header overflowing on narrow phones',
			'about.changelog2259.0' => 'Live TV channels can be searched now, just like movies and TV shows — searching finds channels too',
			'about.changelog2259.1' => 'TV show search is fixed: it no longer gives up while the show list is still loading',
			'about.changelog2259.2' => 'Movie and TV show lists now load from the phone first, so browsing feels quicker after the first open',
			'about.changelog2259.3' => 'Movies and TV libraries always show up now, even if every category in them is turned off',
			'about.changelog2259.4' => 'Turning off a country or region now actually hides those categories everywhere — in the lists, the guide and search',
			'about.changelog2259.5' => 'The small Live TV player shows video again, not just sound',
			'about.changelog2259.6' => 'Settings now shows what your last search found, and where it came from, so a search that finds nothing can be figured out',
			'about.changelog2258.0' => 'Live TV now plays in a small player at the top of the guide on your phone, so you can watch while you browse what\'s on',
			'about.changelog2258.1' => 'Tapping another channel in the guide switches the small player to that channel — scrolling the guide never restarts it',
			'about.changelog2258.2' => 'The small player has play/pause, mute and a fullscreen button, and catch-up still works from the guide',
			'about.changelog2258.3' => 'Turning the phone sideways plays video full screen like before — the small player is for holding the phone upright',
			'about.changelog2258.4' => 'The library title no longer runs off the edge on narrow phones — long names like trex — Movies now shorten with …',
			'about.changelog2257.0' => 'Your channels, movies and shows are now saved on the phone, so they load straight away instead of downloading every time you open the app',
			'about.changelog2257.1' => 'When the saved copy gets old, the app shows it straight away and quietly fetches the new one in the background',
			'about.changelog2257.2' => 'Refresh playlists in IPTV settings now clears the saved copy too, so you always get fresh data',
			'about.changelog2257.3' => 'The saved copy is per connection, so two IPTV sources never mix each other up',
			'about.changelog2257.4' => 'Pictures and posters still load from the internet as before — only the lists are saved',
			'about.changelog2256.0' => 'Updates now download inside the app, with an Install button when the download finishes — no browser needed',
			'about.changelog2256.1' => 'Name initials are now Category initials: turning one off hides every category with it, so you can switch off a whole region at once',
			'about.changelog2256.2' => 'The initials list is in alphabetical order',
			'about.changelog2256.3' => 'Search now uses the full series list as well as the per-category sweep, so TV shows are found even when the per-category calls come back empty',
			'about.changelog2256.4' => 'New Series catalog readout in IPTV settings shows whether the catalog loads on your phone',
			'about.changelog2255.0' => 'Search now finds TV shows, even the first time you search after opening the app',
			'about.changelog2255.1' => 'You can search inside one library — pick it above the search results',
			'about.changelog2255.2' => 'Catch-up is here: Watch from start sits next to Play, and a show that\'s already on offers Start from beginning',
			'about.changelog2255.3' => 'The live scrubber now covers the show you\'re watching, or the hour block when there\'s no guide info',
			'about.changelog2255.4' => 'Fixed the catch-up window so it reaches back days, not seconds',
			'about.changelog2254.0' => 'Search finds TV shows again — a query matching lots of movies no longer hides the series',
			'about.changelog2254.1' => 'Search results are grouped into Movies, TV Shows, Live TV and other libraries, with chips to jump between them',
			'about.changelog2254.2' => 'The TV guide now shows Loading guide… while it loads, and a tap-to-retry message when it fails',
			'about.changelog2254.3' => 'The guide loads the quick per-channel data first while the big guide file downloads in the background',
			'about.changelog2254.4' => 'Name initials can be turned off in IPTV settings — repeating initials like EN, ES or NF, grouped with the categories',
			'about.changelog2253.0' => 'IPTV favourites: one favourites screen for channels, movies and TV shows — favourites now stick',
			'about.changelog2253.1' => 'Movies and TV libraries have a Categories tab with the provider\'s own categories',
			'about.changelog2253.2' => 'Movies can be downloaded now',
			'about.changelog2253.3' => 'The TV guide is saved on the phone, so it loads faster and survives a restart',
			'about.changelog2253.4' => 'The guide now comes from your login, like TiviMate',
			'about.changelog2253.5' => 'Search finds IPTV movies and shows again',
			'about.changelog2253.6' => 'Movies browse loads again, and series titles no longer carry the category tag',
			'about.changelog2253.7' => 'This version needs one fresh install (uninstall, then install) — after that, updates install over the top',
			'about.changelog2252.0' => 'TV guide (EPG) now loads for IPTV channels',
			'about.changelog2252.1' => 'EPG settings: how many days to load, how often it updates, past days to keep',
			'about.changelog2252.2' => 'TV/Series library now loads — one bad row no longer kills the whole catalog',
			'about.changelog2252.3' => 'Categories split into Live TV, Movies and TV/Series — each opens and closes on its own',
			'about.changelog2252.4' => 'Channels with no guide data show tappable one-hour blocks saying No information available, with catch-up where the channel supports it',
			'about.changelog2252.5' => 'Check for updates above About — downloads new releases from GitHub and installs over the top',
			'about.changelog2252.6' => 'Subtle loading line under the guide while the EPG loads',
			'about.changelog2251.0' => 'New name throughout the app',
			'about.changelog2251.1' => 'Blue app icon',
			'about.changelog2251.2' => 'Add IPTV on first start — no Plex needed',
			'about.changelog2251.3' => 'Movies and Series Recommended now loads',
			'about.changelog2251.4' => '“Trex — Live TV” removed from Libraries — live TV only lives in Live TV',
			'about.changelog2251.5' => 'Live TV source picker: All sources, HOME PC, Trex',
			'about.changelog2251.6' => 'New IPTV settings at Settings → Connections → IPTV: connections, turn categories on/off, Show all / Hide all, Refresh playlists, Show catch-up badge',
			'about.changelog2251.7' => 'Catch-up badge on guide channels for channels that support it',
			'about.changelog2251.8' => 'M3U category filter now works in Live TV and search',
			'about.changelog2250.0' => 'First release, based on Plezy 2.25.0',
			'about.changelog2250.1' => 'M3U and Xtream Codes import: Add connection → M3U / Xtream Codes',
			'about.changelog2250.2' => 'Live TV from IPTV in the Live TV section; movies and series in the Library',
			'about.changelog2250.3' => 'Country/region filter on each connection\'s edit screen',
			'about.changelog2272.0' => 'Settings → IPTV has a new "Connection refusals" row: every time the provider refuses a request, the app now records what it answered — the status, the response headers and the first bit of the response body — so the cause can be read off the phone instead of guessed at',
			'about.changelog2272.1' => 'Nothing about the refusal itself changed — same banner, same retries; this only writes down what the app already saw. No usernames or passwords are ever stored in the log',
			'about.changelog2273.0' => 'Zapping and retuning now wait for the old stream to finish closing before opening the next one — on a one-connection line the old stream used to stay counted while the new one opened, which the provider reads as two streams at once and blocks the account for',
			'about.changelog2273.1' => 'A refused stream is never retried any more — it goes straight to the access-denied message instead of re-opening again and again, which reads as an attack. A busy line (458) can still retry once, after waiting',
			'about.changelog2273.2' => 'Catalog, guide and search-index work now waits until nothing is playing, and a guide row scrolled away stops its fetch instead of finishing unobserved',
			'about.changelog2273.3' => 'After a refusal the app waits five minutes before asking the provider again, instead of re-probing it on every return to the app',
			'about.changelog2274.0' => 'Browsing a stale catalog no longer re-downloads it on its own — the refresh now goes through the weekly catalog sync, so one fetch updates the saved copy, the search index and what you see, and a partial answer from the provider can no longer overwrite a good saved list',
			'about.changelog2274.1' => 'Search results now come back best match first instead of in the order they were saved, and a short search term can no longer pull thousands of rows into memory at once',
			'about.changelog2274.2' => 'The category names now update when the catalog refreshes, instead of staying as they were until the next restart',
			'about.changelog2275.0' => 'Typing a search no longer talks to the provider at all — results come from the copy saved on the phone, and only pressing Enter goes online to refresh a section that has not been downloaded yet',
			'about.changelog2275.1' => 'Search is much faster now: a common search went from about half a second to about 20 milliseconds, and an exact title like Game of Thrones now comes first instead of being cut off by shorter near-matches',
			'about.changelog2275.2' => 'When the provider closes a download halfway through, the catalog refresh tries once more before giving up — only for a manual refresh or an Enter search, never in the background',
			'about.changelog2275.3' => 'The wait after each keystroke is now 100 milliseconds instead of 500, so results start appearing almost as you type',
			'about.changelog2277.0' => 'The catalog now refreshes itself in the background once a week, so search stays fast without you opening the app — it never runs while you are watching, and it never re-downloads a catalog that is already up to date',
			'about.changelog2277.1' => 'Opening the app after it was in the background checks whether the catalog is due for a refresh, and Settings → IPTV now shows when the last background refresh ran and what happened',
			'about.changelog2278.0' => 'Movies and episodes you stop partway through now show up in Continue Watching, so you can pick up where you left off instead of starting over',
			'about.changelog2278.1' => 'Finishing a movie or episode removes it from Continue Watching, and stopping in the first few seconds doesn\'t add one',
			'about.changelog2278.2' => 'Opening a series now takes you to the episode you were watching',
			'about.changelog2280.0' => 'Series search works again: when the provider only sends back part of the series list, the app now saves the shows it did get instead of throwing the whole list away, so you can search what it has while it keeps trying for the rest',
			'about.changelog2280.1' => 'A half-downloaded series list no longer gets saved as if it were the whole catalog, so one bad download can\'t leave the library half-empty',
			'about.changelog2280.2' => 'Categories you turn off are now skipped when the catalog is saved, so they take up no space and never show up in search — what your phone stores is smaller and there is less to search through',
			'about.changelog2280.3' => 'Long-pressing a channel in the guide now shows its category, and you can hide or show the whole category from there',
			'about.changelog2280.4' => 'Refreshing the catalog no longer says it failed when it kept the shows it already had',
			'about.changelog2281.0' => 'Series search now finds shows that were missing: their details sometimes arrive as a list instead of a single value, and the app used to throw those shows away',
			'about.changelog2281.1' => 'Movies and live channels get the same protection, so a mistyped detail can no longer drop a title from search',
			'about.changelog2282.0' => 'The TV guide no longer loads the whole channel list in one big chunk - it reads it as it arrives, so opening the guide uses far less memory',
			'about.changelog2282.1' => 'Picking a day up to a week ahead in the guide now shows its programmes instead of coming up empty',
			'about.changelog2282.2' => 'The guide only downloads its big channel list when the quick per-channel lookup has nothing for the channel - it no longer re-downloads in the background for no reason',
			'about.changelog2282.3' => 'Old saved guide entries are now cleared out automatically instead of piling up on your phone',
			'about.changelog2283.0' => 'Turning a group back on now brings its channels and shows back right away, instead of leaving them missing until the next catalog sync',
			'about.changelog2283.1' => 'The groups screen now counts groups instead of categories, and each row says its count covers Live TV, Movies and TV Series',
			'about.changelog2283.2' => 'Show all now turns every group back on, including ones too small to have their own switch',
			'about.changelog2283.3' => 'When a search comes up empty because a group is turned off, it now names the group',
			'about.changelog2284.0' => 'The TV guide is back to one block per hour when a channel has no guide data, so you can pick a single hour to watch from the start on channels that offer catch-up',
			'about.changelog2284.1' => 'Channels with no guide data no longer show one big block for the whole guide window',
			'about.changelog2285.0' => 'When the TV guide can\'t reach the guide data, it now says so with a retry button instead of showing empty hour blocks all day',
			'about.changelog2285.1' => 'Tapping retry on a failed guide row now actually tries again instead of failing instantly for five minutes',
			'about.changelog2285.2' => 'The guide no longer gets stuck empty after you watch TV — it reloads once playback stops',
			'about.changelog2285.3' => 'Last updated in the guide settings now only changes when guide data actually arrived, and a new Last attempt line shows when it last tried',
			'about.changelog2286.0' => 'You can now add your own guide sources in Settings → IPTV → EPG sources — any XMLTV web address, checked when you add it',
			'about.changelog2286.1' => 'Long-press a channel in the guide and pick EPG details to see which guide serves it, or assign a guide to it by hand when nothing matches automatically',
			'about.changelog2286.2' => 'Channels with no guide are listed in one place, grouped by why — no source, no match, source failed, or not loaded yet — with an Assign button on each',
			'about.changelog2286.3' => 'Reload TV details re-fetches the channel list and the guide and reports what loaded',
			'about.changelog2286.4' => 'The guide can refresh itself at a time you pick (04:00 by default) and when the channel list changes',
			'about.changelog2287.0' => 'The guide now fills in the later days when a channel\'s short guide list runs out — programmes from the full guide show up instead of empty blocks',
			'about.changelog2287.1' => 'Channels you\'ve already looked at now pick up a refreshed guide instead of showing yesterday\'s listings until tomorrow',
			'about.changelog2287.2' => 'Playlist channels without a guide ID now match the guide by name, so they show programmes instead of nothing',
			'about.changelog2287.3' => 'The same programme no longer shows twice in the guide when the guide lists it twice',
			'about.changelog2289.0' => 'Reload TV details and Update now now say plainly what happened — if the panel denies access or doesn\'t answer, the report names it, and it names whether the guide feed loaded but matched none of your channels',
			'about.changelog2289.1' => 'Reload TV details and Update now show a spinner while they work, so a tap no longer looks dead while the guide loads',
			'about.changelog2289.2' => 'Channels stuck with an empty guide from an older version now refetch instead of showing empty blocks forever',
			'about.changelog2289.3' => 'The guide shows a banner when the panel denies access or doesn\'t answer, with a retry button',
			'about.changelog2288.0' => 'The guide now only keeps the programmes it can show, so it uses less memory while you browse',
			'about.changelog2288.1' => 'When a guide source reports it hasn\'t changed, the app skips downloading it again and reuses the copy it already has',
			'about.changelog2290.0' => 'The app now only keeps the categories you\'ve switched on in memory and on disk — hidden categories are removed after each download, so the app uses far less memory on phones and TV sticks',
			'about.changelog2290.1' => 'Turning a category back on brings its shows back right away when they\'re still saved; when they were removed, the app says so and offers a refresh to bring them back',
			'about.changelog2290.2' => 'Favourites and Continue Watching still open for shows in a category you\'ve since switched off',
			'about.changelog2290.3' => 'When the phone runs low on memory, the app drops its in-memory catalogues and guide and reloads them from disk instead of being closed',
			'about.changelog2294.0' => 'The guide matcher now recognises channels whose names use numbered parts like beIN SPORTS 01, and channels with no ID whose country is known',
			'about.changelog2294.1' => 'When a channel name still matches more than one guide channel, the app now picks the one whose name matches exactly, or the copy that actually has programmes showing now',
			'about.changelog2294.2' => 'Reload TV details now splits \'matched but no programmes\' into channels the feed declares but never schedules and channels whose programmes fall outside the loaded window, and counts matches across all channels including hidden ones',
			'about.changelog2294.3' => 'Each guide row now says whether its programmes came from the quick channel lookup or from the downloaded guide, and the EPG details view says the same',
			'about.changelog2294.4' => 'The unmatched sample in Reload TV details now shows one channel per reason instead of the first five in the list',
			'about.changelog2293.0' => 'Settings → IPTV has a Catalog mode: Low RAM (the default — only the categories you have turned on are stored) or Instant search (the whole catalog is stored, so search is instant — it uses more memory and a larger cache file)',
			'about.changelog2293.1' => 'Switching modes re-syncs the catalog so the lists, the saved cache and search all agree under the new mode',
			'about.changelog2293.2' => 'The debug log export also withholds web addresses that appear inside a list of settings, not just on their own',
			'about.changelog2292.0' => 'At startup the app now loads the channel list first, then movies and series one at a time, instead of all three at once — the startup memory spike is much smaller on phones and TV sticks',
			'about.changelog2292.1' => 'When the phone is already low on memory at startup, movies and series are skipped and load later when you open them, instead of pushing the app toward being closed',
			'about.changelog2292.2' => 'Settings → Logs has an Export debug file button: one file with all settings, logs, errors and app info, with server addresses and passwords kept out of it',
			'about.changelog2292.3' => 'The channel, movie and series lists are now read from their saved files inside the background worker instead of being copied through in full first',
			'about.changelog2291.0' => 'The guide now matches channels by their display names as well as their channel IDs, and ignores quality tags like HD and country prefixes like US - when comparing names',
			'about.changelog2291.1' => 'When a name matches more than one guide channel, the app no longer guesses — it says so, and you can pick the right one with Assign EPG',
			'about.changelog2291.2' => 'Reload TV details now reports how each channel matched and why the rest didn\'t, with a sample of the feed\'s channels and of the channels still without a guide',
			'about.changelog2291.3' => 'A feed that loads with no channels, or with no programmes in the loaded window, now says so plainly instead of just reporting no matches',
			'about.changelog2276.0' => 'The app no longer waits more than 15 seconds on the startup screen for a slow server to answer — it opens and keeps connecting in the background instead of sitting on the logo',
			'about.changelog2276.1' => 'Downloads now show their titles a moment after the app opens, instead of holding the startup screen while each one is looked up',
			'about.changelog2371.0' => 'New: the beta guide now lands straight in the guide when you pick Live TV — the remote goes to the guide rows instead of sitting in the side menu. You can also pick where the guide opens in Settings → Live TV: the first channel, or where you left off last time.',
			'about.changelog2371.1' => 'Fixed: the mini player no longer uncovers a black box with sound when the picture never arrived — a tune with no real first frame now shows the failed card with a Retry instead. It also waits for the video surface to be ready before it starts, and its watchdog and deadline now wait for the first video packet instead of firing while the channel is still arriving (about 6 seconds on this provider). The preview on a phone also decodes with the picture filter on instead of skipping it, so it looks less blocky.',
			'about.changelog2371.2' => 'New: the top info pane\'s description is bigger — 28 px, the same size as the guide text — so you can read it from the couch. And programme cells no longer show the description under the title; Settings → Live TV has a switch to show the episode name or number there instead (off by default, and programmes with no episode name or number show no second line).',
			'about.changelog2371.3' => 'Fixed: the startup crash report no longer counts every healthy heartbeat as a blocked screen — it now measures how late each beat really was. The log you send now includes the newest lines instead of the ones from when you opened the Logs screen, and the crash trace now puts the blocked thread first so the next crash names what was stuck. Discover also stops loading the home screen twice at startup, and reloads after coming back to the app now wait for the first frame.',
			'about.changelog2371.4' => 'Fixed: the long-press description box on the Logs screen now uses the Android system keyboard, so you can voice type the description on the TV instead of the app\'s own keyboard.',
			'about.changelog2371.5' => 'New: opening Live TV the first time is quicker — the guide paints first and the programme listings warm up after it, instead of holding the first screen while they load.',
			'about.changelog2372.0' => 'Fixed: the app no longer crashes on startup on the older Fire TV Stick (Android 9) — the downloads code touched a system feature that only exists on Android 10 and up, so the app died seconds after opening, every time. Every part of it is now guarded on older Android, and downloads, backup exports and debug-log saves on the Stick go to the shared Downloads folder when storage permission is granted, or the app folder when it isn\'t. Nothing changes on Android 10 and up.',
			'about.changelog2372.1' => 'Fixed: the launcher icon is the original one again, with normal padding — the bigger Fire TV tile mark from 1.6.45 filled the whole icon edge to edge on phones and other launchers. The Fire TV tile itself is still to be figured out.',
			'about.changelog2379t1.0' => 'New (TEST BUILD ONLY — not the 1.6.60 ship build): the \'Mini-player engine\' choice gains two more methods to try — libVLC and GSY (IJK kernel) — alongside ExoPlayer (SurfaceView, Flutter Texture, TextureView) and fvp. It takes effect on the next channel you tune, so each method can be tried on your own TV.',
			'about.changelog2379t1.1' => 'Note: GSY only appears on 64-bit ARM devices (phone and Quest) — the Fire Stick and Streamer do not list it, because its video library is not built for them.',
			'about.changelog2379t1.2' => 'Note: libVLC and GSY cannot hand their player to fullscreen the way ExoPlayer can — going fullscreen from one of those previews starts the channel again on the big player instead of carrying the preview over.',
			'about.changelog2379t1.3' => 'Note: libVLC sends only the User-Agent header, and GSY has no tunnel-proxy setting in this build — if a channel plays on ExoPlayer or fvp but not on libVLC or GSY, the log will say which one it was.',
			'about.changelog2379t1.4' => 'Note: this test build is bigger than the ship build on purpose — the extra video libraries add tens of megabytes per device — and it will never be offered as an update to the ship build.',
			'about.changelog2379.0' => 'New: Settings → Live TV now has a \'Mini-player engine\' choice — the small preview can play on ExoPlayer through a SurfaceView (as before), a Flutter Texture, a TextureView, or fvp. It takes effect on the next channel you tune, so each method can be tried on your own TV.',
			'about.changelog2379.1' => 'Fixed: the preview now records how it presents — the frame count at the first frame and again 5 and 10 seconds later, plus what its video output really is at the moment it shows the picture, instead of blank values — so the next black preview with sound leaves evidence instead of a single frame count.',
			'about.changelog2379.2' => 'Note: fvp is skipped on phones running Android 16 or newer (a known crash in its video library on those phones) and falls back to ExoPlayer instead — it still runs on the TV Stick and Streamer.',
			'about.changelog2379.3' => 'Note: going fullscreen from the preview and coming back keeps the same stream playing — switching to fullscreen and back no longer starts the channel again.',
			'about.changelog2379.4' => 'Note: the Texture and TextureView methods show the preview as a normal part of the guide — it scrolls with the guide instead of sitting in a separate layer behind it.',
			'about.changelog2379.5' => 'Note: the subtitle font is now a small Latin-only set instead of the full 14.7 MB font, to make room for the new preview methods — subtitles in Chinese, Japanese or Korean will show missing glyphs instead of those characters.',
			'about.changelog2378.0' => 'New: the small preview player now plays on the platform player instead of the old video engine — a tune that played audio with no video now shows a picture, so the \'Could not start the live channel\' card stops appearing for it.',
			'about.changelog2378.1' => 'Fixed: leaving the Live TV tab now closes the live stream — the preview stops instead of playing on in the background, so a Plex episode opened afterwards starts straight away instead of waiting on the stuck preview.',
			'about.changelog2378.2' => 'New: holding Back in Live TV now jumps to the big player for the channel that\'s playing — no need to find the channel in the guide again. A quick press of Back works exactly as before.',
			'about.changelog2378.3' => 'Fixed: resuming a Plex episode no longer freezes — the resume seek now works instead of failing and replaying the same stuck spot.',
			'about.changelog2377.0' => 'Fixed: a live channel that stops mid-programme now tries to reconnect — up to two times — instead of sitting on a finished screen. While it reconnects you see \'Reconnecting…\', and if it still can\'t come back it tells you the stream was interrupted.',
			'about.changelog2377.1' => 'Fixed: the small preview player now waits for the picture to settle before showing it, and no longer mistakes a screen resize for a first frame — the black preview with sound should be gone.',
			'about.changelog2377.2' => 'Fixed: coming back to the app after a long time away no longer freezes it — the reconnection work after a resume is now spread out instead of all firing at once, and servers that just answered aren\'t probed again.',
			'about.changelog2377.3' => 'Fixed: guide rows now show the programmes for the hours on screen — a saved channel match that has no programmes in those hours is re-matched to one that does, and matches for channels that vanished from the guide are cleared.',
			'about.changelog2377.4' => 'Fixed: pictures from a dead image host are no longer requested over and over — a failed picture is remembered for a while and the tile shows its placeholder straight away instead of waiting on another timeout.',
			'about.changelog2377.5' => 'Improved: the freeze and crash reports now say more about what the app was doing — which screen thread was stuck, and how long the app had been away before it came back.',
			'about.changelog2376.0' => 'Fixed: the guide now fills almost instantly when you open it — a warm start serves the saved guide right away instead of waiting for a fresh download.',
			'about.changelog2376.1' => 'Fixed: Update now no longer re-downloads the guide minutes after it was just loaded.',
			'about.changelog2376.2' => 'Fixed: guide rows no longer show \'Guide couldn\'t load\' while the programme feed is still loading — they wait and fill in when it lands.',
			'about.changelog2376.3' => 'Fixed: more channels now show guide data, with a new name-word match for channels that have no guide id.',
			'about.changelog2376.4' => 'Fixed: the guide fills faster on Fire TV Stick, with more guide requests running at once.',
			'about.changelog2376.5' => 'Fixed: coming back to the guide no longer reloads everything from scratch.',
			'about.changelog2375.0' => 'Fixed: the guide no longer freezes while it rebuilds the channel list or reloads the programme guide — the heavy work is chunked, and the channel list survives a memory-pressure trim instead of being rebuilt from scratch.',
			'about.changelog2375.1' => 'Fixed: when the programme feed has just failed, the guide stops grinding through every channel and waits instead of logging the same failure fifty times.',
			'about.changelog2375.2' => 'Fixed: the category menu no longer opens under the status bar — All categories is tappable again.',
			'about.changelog2375.3' => 'Added: a Live TV filter on the search screen, so a search can be narrowed to live channels only.',
			'about.changelog2375.4' => 'Added: a favorite button on the channel detail screen — it adds the channel to the Favorites category.',
			'about.changelog2374.0' => 'Fixed: the Reload Guide button in the guide now really reloads the guide — it checks the provider with one request instead of trusting an old refusal, then reloads the guide from the saved data, so the rows fill in again.',
			'about.changelog2374.1' => 'Fixed: when the provider is still refusing the guide, Reload Guide now says so on screen instead of silently doing nothing.',
			'about.changelog2373.0' => 'Fixed: the mini player no longer shows a black picture with sound when the first frame never really arrived — it now waits for a real frame before uncovering, instead of trusting a restart that only meant the video output changed.',
			'about.changelog2373.1' => 'Fixed: a tiny shift of the preview box no longer tears the picture down mid-tune — the preview rectangle stays put until the first frame has shown.',
			'about.changelog2373.2' => 'Fixed: the mini player now waits until the video surface has settled before it starts, and the log you send names which check failed when it was not ready.',
			'about.changelog2373.3' => 'Fixed: on the channels that retry with the other video output, the subtitle bar no longer sits on top of the picture — it hides when the picture is drawn by the graphics output.',
			'about.changelog2373.4' => 'Removed: the "Mini-player uses ExoPlayer" switch in Settings → Live TV is gone — that preview never worked on this provider, and the usual player is the only preview now.',
			'serverSelection.noServersFoundForAccount' => ({required Object username, required Object email}) => 'No servers found for ${username} (${email})',
			'serverSelection.failedToLoadServers' => ({required Object error}) => 'Failed to load servers: ${error}',
			'serverSelection.noValidServers' => 'No usable servers were found on this account',
			'hubDetail.title' => 'Title',
			'hubDetail.releaseYear' => 'Release Year',
			'hubDetail.dateAdded' => 'Date Added',
			'hubDetail.rating' => 'Rating',
			'hubDetail.noItemsFound' => 'No items found',
			'logs.clearLogs' => 'Clear Logs',
			'logs.copyLogs' => 'Copy Logs',
			'logs.uploadLogs' => 'Submit log to GitHub',
			'logs.exportDebugDialogTitle' => 'Save debug file',
			'logs.lastAutoDump' => 'Last auto-dump',
			'logs.copyAutoDumpPath' => 'Copy auto-dump path',
			'logs.exportDebugLog' => 'Export debug log',
			'logs.exportDebugLogDescription' => 'Saves the full log file with settings, memory and last crash',
			'logs.benchmarkMode' => 'Benchmark mode',
			'logs.benchmarkModeDescription' => 'Record the fixed benchmark journey (startup, guide, search, reload, playback) and write its JSON report next to the debug export. For measuring performance, not everyday use.',
			'logs.storageFullMessage' => ({required Object free, required Object needed, required Object shortfallMb}) => 'Storage full — only ${free} free, but this debug file needs about ${needed}. Free at least ${shortfallMb} MB and try again.',
			'logs.uploadLogsDescription' => 'Sends your debug log — redacted on this device first — to our GitHub repo as an issue, so it comes to us instead of the app maker\'s server',
			'logs.uploadLogsLongPressHint' => 'Long-press to add a description',
			'logs.uploadDescriptionTitle' => 'Describe this log',
			'logs.uploadDescriptionMessage' => 'What were you doing, or what should we look for? Your note is sent with the log.',
			'logs.uploadDescriptionHint' => 'e.g. import failed on the Streamer',
			'logs.copyLogsDescription' => 'Copies the newest log lines to the clipboard',
			_ => null,
		} ?? switch (path) {
			'logs.clearLogsDescription' => 'Clears the on-screen log buffer',
			'logs.clearLogsConfirmTitle' => 'Clear logs?',
			'logs.clearLogsConfirmMessage' => 'This deletes all saved logs and can\'t be undone.',
			'logs.clearLogsConfirm' => 'Clear logs',
			'logs.shareAutoDump' => 'Share',
			'logs.autoDumpTapToShare' => 'Tap to share the saved file',
			'startup.failedTitle' => 'PlenTV could not start',
			'startup.failedBody' => 'Something went wrong during startup. The details below identify what failed.',
			'startup.failedBodyRepairable' => 'PlenTV\'s saved settings file is damaged and has to be rebuilt before PlenTV can start. Retrying will not help — choose Repair storage.',
			'startup.phaseLabel' => 'Step',
			'startup.showDetails' => 'Show details',
			'startup.hideDetails' => 'Hide details',
			'startup.copyDetails' => 'Copy details',
			'startup.detailsCopied' => 'Details copied to clipboard',
			'startup.uploadDetails' => 'Submit details to GitHub',
			'startup.repairStorage' => 'Repair storage',
			'startup.repairTitle' => 'Repair stored data?',
			'startup.repairBodyCommon' => 'PlenTV\'s settings file is damaged and cannot be read. Repairing resets every setting to its default.',
			'startup.repairBodyOneCredential' => 'One saved sign-in is damaged and cannot be read. Repairing removes just that one; your other settings are left alone.',
			'startup.repairBodySignInsKept' => 'Your servers and profiles should stay signed in.',
			'startup.repairBodySignInsLost' => 'The key protecting your saved sign-ins cannot be recovered from this file, so you will have to sign in to every server and profile again. Nothing on your media server is affected.',
			'startup.repairBodySessionsUncertain' => 'MDBList and Seerr are stored separately and may or may not survive. PlenTV will tell you exactly what it kept.',
			'startup.repairConfirm' => 'Repair',
			'startup.repairSucceeded' => 'Storage repaired',
			'startup.repairNeedsRestart' => 'Storage repaired — restart required',
			'startup.restartRequiredBody' => 'Your data was repaired, but PlenTV has to start fresh before it can use it. Close PlenTV and open it again.',
			'startup.quitPlezTV' => 'Quit PlenTV',
			'startup.repairFailed' => 'Repair failed',
			'startup.repairKeptSignIns' => 'Your servers and profiles are still signed in.',
			'startup.repairLostSignIns' => 'The key protecting your saved sign-ins could not be recovered. You will have to sign in to every server and profile again.',
			'startup.repairLostSessions' => 'At least one tracker or Seerr connection was lost and has to be reconnected.',
			'startup.backupTitle' => 'A copy of the damaged file was kept',
			'startup.backupWarning' => 'It contains your sign-in credentials. Do not upload or share it.',
			'startup.deleteBackup' => 'Delete copy',
			'startup.backupDeleted' => 'Copy deleted.',
			'startup.previousFailureTitle' => 'PlenTV failed to start last time',
			'startup.survivalModeBanner' => 'Survival mode — only live TV, search, favourites and playback load at startup.',
			'startup.survivalModeLoadMore' => 'Load more',
			'licenses.relatedPackages' => 'Related Packages',
			'licenses.license' => 'License',
			'licenses.licenseNumber' => ({required Object number}) => 'License ${number}',
			'licenses.licensesCount' => ({required Object count}) => '${count} licenses',
			'navigation.libraries' => 'Libraries',
			'navigation.downloads' => 'Downloads',
			'navigation.liveTv' => 'Live TV',
			'navigation.explore' => 'Explore',
			'navigation.accounts' => 'Accounts',
			'explore.title' => 'Explore',
			'explore.selectSource' => 'Select source',
			'explore.rows.watchlist' => 'Watchlist',
			'explore.rows.recommendedMovies' => 'Recommended Movies',
			'explore.rows.recommendedShows' => 'Recommended Shows',
			'explore.rows.trendingMovies' => 'Trending Movies',
			'explore.rows.trendingShows' => 'Trending Shows',
			'explore.rows.popularMovies' => 'Popular Movies',
			'explore.rows.popularShows' => 'Popular Shows',
			'explore.rows.trendingAnime' => 'Trending Anime',
			'explore.rows.suggestedAnime' => 'Suggested Anime',
			'explore.rows.airingAnime' => 'Top Airing Anime',
			'explore.rows.popularAnime' => 'Most Popular Anime',
			'explore.rows.trending' => 'Trending',
			'explore.rows.upcomingMovies' => 'Upcoming Movies',
			'explore.rows.upcomingShows' => 'Upcoming Shows',
			'explore.status.airing' => 'Airing',
			'explore.status.ended' => 'Ended',
			'explore.status.canceled' => 'Canceled',
			'explore.status.upcoming' => 'Upcoming',
			'explore.episodeCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} episode', other: '${n} episodes', ), 
			'explore.cast' => 'Cast',
			'explore.addToWatchlist' => 'Add to Watchlist',
			'explore.removeFromWatchlist' => 'Remove from Watchlist',
			'explore.searchThisTitle' => 'Search this title',
			'explore.addedToWatchlist' => 'Added to watchlist',
			'explore.removedFromWatchlist' => 'Removed from watchlist',
			'explore.watchlistUpdateFailed' => 'Couldn\'t update watchlist',
			'explore.watchlistNoMatch' => 'Couldn\'t match this item to a watchlist',
			'explore.notInLibrary' => 'Not in your library',
			'explore.inTheseLibraries' => 'In these libraries',
			'explore.checkingLibrary' => 'Checking your library...',
			'explore.libraryCheckFailed' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Couldn\'t check ${n} server', other: 'Couldn\'t check ${n} servers', ), 
			'explore.emptyTitle' => 'Nothing here yet',
			'explore.emptyMessage' => ({required Object source}) => 'Rows from ${source} will appear here once they have content.',
			'explore.searchHint' => ({required Object source}) => 'Search ${source}',
			'explore.searchEmpty' => ({required Object query}) => 'No results for "${query}"',
			'explore.searchPrompt' => ({required Object source}) => 'Search for movies and shows on ${source}.',
			'explore.searchFailed' => 'Search failed. Check your connection and try again.',
			'explore.badge.rankPopular' => ({required Object n}) => '#${n} popular',
			'explore.badge.rankAiring' => ({required Object n}) => '#${n} airing',
			'explore.badge.rankRated' => ({required Object n}) => '#${n} rated',
			'explore.badge.rankTrending' => ({required Object n}) => '#${n} trending',
			'explore.badge.rankSeasonal' => ({required Object n, required Object season}) => '#${n} in ${season}',
			'explore.badge.watchingNow' => ({required Object n}) => '${n} watching',
			'explore.badge.available' => 'Available',
			'explore.badge.partiallyAvailable' => 'Partly available',
			'explore.badge.availableIn4k' => '4K available',
			'explore.badge.requested' => 'Requested',
			'explore.badge.pendingApproval' => 'Pending approval',
			'explore.badge.processing' => 'Processing',
			'explore.badge.declined' => 'Declined',
			'explore.badge.requestFailed' => 'Request failed',
			'explore.badge.requested4k' => '4K requested',
			'explore.badge.seasonsAvailable' => ({required Object available, required Object total}) => '${available}/${total} seasons',
			'explore.badge.nextEpisodeIn' => ({required Object episode, required Object duration}) => 'Ep ${episode} in ${duration}',
			'explore.badge.nextAiringIn' => ({required Object duration}) => 'Next in ${duration}',
			'explore.badge.episodesShort' => ({required Object n}) => '${n} eps',
			'explore.badge.minutesPerEpisode' => ({required Object n}) => '${n} min/ep',
			'explore.badge.adult' => '18+',
			'explore.stats.listed' => ({required Object n}) => '${n} listed',
			'explore.stats.viewersDay' => ({required Object n}) => '${n} watched today',
			'explore.stats.viewersWeek' => ({required Object n}) => '${n} watched this week',
			'explore.stats.viewersMonth' => ({required Object n}) => '${n} watched this month',
			'explore.stats.viewersYear' => ({required Object n}) => '${n} watched this year',
			'explore.stats.viewersAllTime' => ({required Object n}) => '${n} viewers',
			'explore.stats.planning' => ({required Object n}) => '${n} planning to watch',
			'explore.stats.favorited' => ({required Object n}) => '${n} favorites',
			'explore.stats.dropRate' => ({required Object percent}) => '${percent} dropped it',
			'explore.stats.comments' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} comment', other: '${n} comments', ), 
			'explore.stats.votes' => ({required Object n}) => '${n} votes',
			'explore.stats.watching' => ({required Object n}) => '${n} watching it',
			'explore.stats.completed' => ({required Object n}) => '${n} completed',
			'explore.stats.onHold' => ({required Object n}) => '${n} on hold',
			'explore.stats.dropped' => ({required Object n}) => '${n} dropped',
			'explore.season.winter' => 'Winter',
			'explore.season.spring' => 'Spring',
			'explore.season.summer' => 'Summer',
			'explore.season.fall' => 'Fall',
			'explore.season.withYear' => ({required Object season, required Object year}) => '${season} ${year}',
			'explore.format.tv' => 'TV',
			'explore.format.tvShort' => 'TV Short',
			'explore.format.movie' => 'Movie',
			'explore.format.special' => 'Special',
			'explore.format.ova' => 'OVA',
			'explore.format.ona' => 'ONA',
			'explore.format.music' => 'Music',
			'explore.format.other' => 'Other',
			'explore.sourceMaterial.original' => 'Original',
			'explore.sourceMaterial.manga' => 'Manga',
			'explore.sourceMaterial.lightNovel' => 'Light novel',
			'explore.sourceMaterial.novel' => 'Novel',
			'explore.sourceMaterial.visualNovel' => 'Visual novel',
			'explore.sourceMaterial.game' => 'Game',
			'explore.sourceMaterial.webComic' => 'Web comic',
			'explore.sourceMaterial.musicRelease' => 'Music',
			'explore.sourceMaterial.otherMedia' => 'Other',
			'explore.creditRole.actor' => 'Actor',
			'explore.creditRole.director' => 'Director',
			'explore.creditRole.writer' => 'Writer',
			'explore.creditRole.producer' => 'Producer',
			'explore.creditRole.creator' => 'Creator',
			'explore.creditRole.composer' => 'Composer',
			'explore.relation.prequel' => 'Prequel',
			'explore.relation.sequel' => 'Sequel',
			'explore.relation.sideStory' => 'Side story',
			'explore.relation.spinOff' => 'Spin-off',
			'explore.relation.alternativeVersion' => 'Alternative version',
			'explore.relation.summary' => 'Summary',
			'explore.relation.parentStory' => 'Parent story',
			'explore.relation.adaptation' => 'Adaptation',
			'explore.relation.other' => 'Related',
			'explore.broadcast' => ({required Object day, required Object time}) => 'Airs ${day} at ${time}',
			'explore.broadcastWithZone' => ({required Object day, required Object time, required Object timezone}) => 'Airs ${day} at ${time} ${timezone}',
			'explore.detail.originalTitle' => 'Original title',
			'explore.detail.alsoKnownAs' => 'Also known as',
			'explore.detail.studios' => 'Studios',
			'explore.detail.country' => 'Country',
			'explore.detail.language' => 'Language',
			'explore.detail.released' => 'Released',
			'explore.detail.physicalRelease' => 'On disc',
			'explore.detail.ended' => 'Ended',
			'explore.detail.addedOn' => ({required Object date}) => 'Added ${date}',
			'explore.detail.yourRating' => 'Your rating',
			'explore.detail.budget' => 'Budget',
			'explore.detail.revenue' => 'Box office',
			'explore.detail.contentAdvisory' => 'Age guidance',
			'explore.detail.tags' => 'Tags',
			'explore.detail.revealSpoilerTags' => 'Show spoiler tags',
			'explore.detail.links' => 'Links',
			'explore.detail.watchOn' => 'Watch on',
			'explore.detail.watchTrailer' => 'Watch trailer',
			'explore.detail.openOn' => ({required Object site}) => 'Open on ${site}',
			'explore.detail.crew' => 'Crew',
			'explore.detail.ratings' => 'Ratings',
			'explore.detail.schedule' => 'Schedule',
			'explore.detail.recommendedByUsers' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Recommended by ${n} user', other: 'Recommended by ${n} users', ), 
			'explore.detail.recommendedBy' => ({required Object who}) => 'Recommended by ${who}',
			'explore.detail.favoritedBy' => ({required Object who}) => 'Favorited by ${who}',
			'explore.detail.unairedEpisodes' => ({required Object n}) => '${n} not aired yet',
			'explore.detail.recommendedByPercent' => ({required Object percent}) => 'Recommended by ${percent} of viewers',
			'explore.detail.relatedTitles' => 'Related titles',
			'explore.detail.background' => 'Background',
			'explore.detail.trailerUnavailable' => 'Couldn\'t open the trailer on this device',
			'explore.detail.linkUnavailable' => 'Couldn\'t open this link on this device',
			'explore.totalResults' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} result', other: '${n} results', ), 
			'liveTv.title' => 'Live TV',
			'liveTv.settingsDescription' => 'Choose which servers show Live TV, and which tab opens first',
			'liveTv.settingsHint' => 'Turn a server off to hide its channels from the guide. Its libraries are not affected.',
			'liveTv.settingsEmpty' => 'No Live TV servers connected',
			'liveTv.settingsEmptyHint' => 'Connect a server with Live TV to see it here.',
			'liveTv.fromServer' => ({required Object server}) => 'Live TV from ${server}',
			'liveTv.guide' => 'Guide',
			'liveTv.noChannels' => 'No channels available',
			'liveTv.noDvr' => 'No DVR configured on any server',
			'liveTv.serverUnavailable' => 'Live TV server is not available.',
			'liveTv.serverNotConnected' => 'Live TV server is not connected.',
			'liveTv.noPrograms' => 'No program data available',
			'liveTv.noInformationAvailable' => 'No information available',
			'liveTv.liveStreamFailed' => 'Live stream failed',
			'liveTv.unknownProgram' => 'Unknown Program',
			'liveTv.unknownHub' => 'Unknown',
			'liveTv.unknownError' => 'Unknown error',
			'liveTv.channelNumber' => ({required Object number}) => 'Channel ${number}',
			'liveTv.unknownChannel' => 'Unknown channel',
			'liveTv.live' => 'LIVE',
			'liveTv.premiereBadge' => 'NEW',
			'liveTv.reloadGuide' => 'Reload Guide',
			'liveTv.softwareDecodeWarning' => ({required Object codec}) => 'This channel needs software decoding (${codec}) — it may stutter on this TV',
			'liveTv.softwareDecodeUnknownCodec' => 'this codec',
			'liveTv.staleFeedBanner' => 'The TV guide is out of date — it has not updated in over a day.',
			'liveTv.staleFeedReload' => 'Reload guide',
			'liveTv.loadingGuide' => 'Loading guide…',
			'liveTv.guideLoadFailed' => 'Guide couldn\'t load — tap to retry',
			'liveTv.searchGuide' => 'Search Guide',
			'liveTv.searchHint' => 'Search channels & programs',
			'liveTv.searchNoResults' => ({required Object query}) => 'No matches for "${query}"',
			'liveTv.searchJumpNotFound' => 'That channel isn\'t in the guide any more — try refreshing it.',
			'liveTv.cableBox.groups' => 'Groups',
			'liveTv.cableBox.favorites' => 'Favorites',
			'liveTv.cableBox.allChannels' => 'All channels',
			'liveTv.cableBox.noChannelsInGroup' => 'No channels in this group',
			'liveTv.cableBox.allChannelsHidden' => 'All channels are hidden — turn some on in Settings → IPTV → Categories',
			'liveTv.cableBox.noFavoriteChannels' => 'No favourite channels yet — long-press a channel and choose Add to Favorites',
			'liveTv.cableBox.search' => 'Search',
			'liveTv.cableBox.searchChannels' => 'Search channels',
			'liveTv.cableBox.searchHistory' => 'Search history',
			'liveTv.cableBox.speakToSearch' => 'Speak to search',
			'liveTv.cableBox.noHistory' => 'No history',
			'liveTv.cableBox.channels' => 'Channels',
			'liveTv.cableBox.programs' => 'Programs',
			'liveTv.cableBox.programDescription' => 'Program description',
			'liveTv.cableBox.watch' => 'Watch',
			'liveTv.cableBox.watchFromStart' => 'Watch from start',
			'liveTv.cableBox.record' => 'Record',
			'liveTv.cableBox.addToFavorites' => 'Add to Favorites',
			'liveTv.cableBox.removeFromFavorites' => 'Remove from Favorites',
			'liveTv.cableBox.hideChannel' => 'Hide channel',
			'liveTv.cableBox.channelOptions' => 'Channel options',
			'liveTv.cableBox.channelProgrammes' => 'Channel programmes',
			'liveTv.cableBox.assignEpg' => 'Assign EPG',
			'liveTv.cableBox.manageVisibility' => 'Manage visibility',
			'liveTv.cableBox.recordings' => 'Recordings',
			'liveTv.cableBox.minutesRemaining' => ({required Object minutes}) => '${minutes} min',
			'liveTv.cableBox.firstRunHint' => 'Long OK: open menu / Left: show groups / Hold Left: go back / Long Left at the edge: jump to now / F: favourite',
			'liveTv.cableBox.noInformation' => 'No information',
			'liveTv.cableBox.watchFullscreen' => 'Watch fullscreen',
			'liveTv.cableBox.failedHttpStatus' => ({required Object status}) => 'HTTP ${status}',
			'liveTv.cableBox.guideOptions' => 'Guide options',
			'liveTv.cableBox.manageGroups' => 'Manage groups',
			'liveTv.cableBox.panelRefused' => 'Panel refused access',
			'liveTv.cableBox.noMatches' => ({required Object query}) => 'No matches for "${query}"',
			'liveTv.cableBox.groupOptions' => 'Group options',
			'liveTv.cableBox.programSection' => 'Program',
			'liveTv.cableBox.channelSection' => 'Channel',
			'liveTv.cableBox.voiceSearchNotInBeta' => 'Voice search isn\'t in this beta yet',
			'liveTv.cableBox.notAvailable' => 'Not available',
			'liveTv.channelsSection' => 'Channels',
			'liveTv.programsSection' => 'Programs',
			'liveTv.now' => 'Now',
			'liveTv.today' => 'Today',
			'liveTv.tomorrow' => 'Tomorrow',
			'liveTv.yesterday' => 'Yesterday',
			'liveTv.midnight' => 'Midnight',
			'liveTv.overnight' => 'Overnight',
			'liveTv.morning' => 'Morning',
			'liveTv.daytime' => 'Daytime',
			'liveTv.evening' => 'Evening',
			'liveTv.lateNight' => 'Late Night',
			'liveTv.whatsOn' => 'What\'s On',
			'liveTv.watchChannel' => 'Watch Channel',
			'liveTv.favorites' => 'Favorites',
			'liveTv.reorderFavorites' => 'Reorder Favorites',
			'liveTv.noFavoriteChannels' => 'No favorite channels',
			'liveTv.noFavoriteChannelsHint' => 'Show all channels, then long-press a channel to add it to your favorites.',
			'liveTv.showAllChannels' => 'Show All Channels',
			'liveTv.allCategories' => 'All categories',
			'liveTv.noChannelsInCategory' => 'No channels in this category',
			'liveTv.noChannelsInCategoryHint' => 'This category has no channels in the guide right now. Pick another category, or turn more categories on in IPTV settings.',
			'liveTv.showAllCategories' => 'Show all categories',
			'liveTv.hideChannel' => 'Hide channel',
			'liveTv.channelCategory' => ({required Object name}) => 'Category: ${name}',
			'liveTv.hideCategory' => 'Hide category',
			'liveTv.showCategory' => 'Show category',
			'liveTv.unhide' => 'Unhide',
			'liveTv.allChannelsHidden' => 'All channels hidden',
			'liveTv.allChannelsHiddenHint' => 'You hid every channel in this guide. Unhide them to see the guide again.',
			'liveTv.unhideAllChannels' => 'Unhide all',
			'liveTv.favoritesLoadFailed' => 'Could not load favorites. Check your connection and try again.',
			'liveTv.favoritesUpdateFailed' => 'Could not update favorites. Check your connection and try again.',
			'liveTv.joinSession' => 'Join Session in Progress',
			'liveTv.watchFromStart' => ({required Object minutes}) => 'Watch from start (${minutes} min ago)',
			'liveTv.startFromBeginning' => 'Start from beginning',
			'liveTv.watchLive' => 'Watch Live',
			'liveTv.goToLive' => 'Go to Live',
			'liveTv.record' => 'Record',
			'liveTv.recordEpisode' => 'Record Episode',
			'liveTv.recordSeries' => 'Record Series',
			'liveTv.recordOptions' => 'Record Options',
			'liveTv.saveTo' => 'Save to',
			'liveTv.recordings' => 'Recordings',
			'liveTv.scheduledRecordings' => 'Scheduled',
			'liveTv.recordingRules' => 'Recording Rules',
			'liveTv.noScheduledRecordings' => 'Nothing scheduled to record',
			'liveTv.manageRecording' => 'Manage recording',
			'liveTv.cancelRecording' => 'Cancel recording',
			'liveTv.cancelRecordingTitle' => 'Cancel this recording?',
			'liveTv.cancelRecordingMessage' => ({required Object title}) => '${title} will no longer be recorded.',
			'liveTv.deleteRule' => 'Delete rule',
			'liveTv.deleteRuleTitle' => 'Delete recording rule?',
			'liveTv.deleteRuleMessage' => ({required Object title}) => 'Future episodes of ${title} will not be recorded.',
			'liveTv.recordingScheduled' => 'Recording scheduled',
			'liveTv.alreadyScheduled' => 'This program is already scheduled',
			'liveTv.dvrAdminRequired' => 'DVR settings require an admin account',
			'liveTv.recordingFailed' => 'Couldn\'t schedule recording',
			'liveTv.recordingTargetMissing' => 'Couldn\'t determine recording library',
			'liveTv.recordNotAvailable' => 'Recording not available for this program',
			'liveTv.recordingCancelled' => 'Recording canceled',
			'liveTv.recordingRuleDeleted' => 'Recording rule deleted',
			'liveTv.processRecordingRules' => 'Re-evaluate rules',
			'liveTv.recordingInProgress' => 'Recording now',
			'liveTv.recordingsCount' => ({required Object count}) => '${count} scheduled',
			'liveTv.editRule' => 'Edit rule',
			'liveTv.editRuleAction' => 'Edit',
			'liveTv.recordingRuleUpdated' => 'Recording rule updated',
			'liveTv.guideReloadRequested' => 'Guide refresh requested',
			'liveTv.guideReloadFailed' => 'Couldn\'t refresh the guide',
			'liveTv.guideReloadRefused' => 'The provider refused the guide right now — showing the saved guide. Try again later.',
			'liveTv.rulesProcessRequested' => 'Rule re-evaluation requested',
			'liveTv.rulesProcessFailed' => 'Couldn\'t re-evaluate recording rules',
			'liveTv.recordShow' => 'Record show',
			'liveTv.recordSettings.startEarly' => 'Start early (seconds)',
			'liveTv.recordSettings.endLate' => 'End late (seconds)',
			'liveTv.recordSettings.newOnly' => 'Only new episodes',
			'liveTv.recordSettings.anyChannel' => 'Record on any channel',
			'liveTv.recordSettings.anyTime' => 'Record at any time',
			'liveTv.recordSettings.skipInLibrary' => 'Skip episodes already in the library',
			'liveTv.recordSettings.keepUpTo' => 'Episodes to keep',
			'liveTv.recordSettings.keepUpToHint' => '0 keeps every episode',
			'liveTv.startingInMinutes' => ({required Object minutes}) => 'Starting in ${minutes} min',
			'liveTv.dayAtTime' => ({required Object day, required Object time}) => '${day} at ${time}',
			'liveTv.invalidPlaybackData' => ({required Object product}) => '${product} returned invalid Live TV playback data',
			'liveTv.failedToStartChannel' => 'Could not start the live channel',
			'liveTv.failedToBuildStreamUrl' => 'Could not build the stream URL',
			'liveTv.playbackStartFailed' => ({required Object reason}) => 'Couldn\'t start the channel: ${reason}',
			'liveTv.channelSwitchFailed' => ({required Object reason}) => 'Couldn\'t switch channel: ${reason}',
			'liveTv.source' => 'Source',
			'liveTv.allSources' => 'All sources',
			'liveTv.noChannelsFromSource' => ({required Object name}) => 'No channels loaded from ${name}',
			'liveTv.noChannelsFromSourceHint' => 'The playlist may still be loading, or the provider did not return any channels. Try reloading the guide.',
			'collections.title' => 'Collections',
			'collections.collection' => 'Collection',
			'collections.empty' => 'Collection is empty',
			'collections.deleteCollection' => 'Delete Collection',
			'collections.deleteConfirm' => ({required Object title}) => 'Delete "${title}"? This can\'t be undone.',
			'collections.deleted' => 'Collection deleted',
			'collections.deleteFailed' => 'Failed to delete collection',
			'collections.deleteFailedWithError' => ({required Object error}) => 'Failed to delete collection: ${error}',
			'collections.selectCollection' => 'Select Collection',
			'collections.collectionName' => 'Collection Name',
			'collections.enterCollectionName' => 'Enter collection name',
			'collections.addedToCollection' => 'Added to collection',
			'collections.errorAddingToCollection' => 'Failed to add to collection',
			'collections.created' => 'Collection created',
			'collections.removeFromCollection' => 'Remove from collection',
			'collections.removeFromCollectionConfirm' => ({required Object title}) => 'Remove "${title}" from this collection?',
			'collections.removedFromCollection' => 'Removed from collection',
			'collections.removeFromCollectionFailed' => 'Failed to remove from collection',
			'collections.removeFromCollectionError' => ({required Object error}) => 'Error removing from collection: ${error}',
			'collections.searchCollections' => 'Search collections...',
			'playlists.title' => 'Playlists',
			'playlists.playlist' => 'Playlist',
			'playlists.noPlaylists' => 'No playlists found',
			'playlists.create' => 'Create Playlist',
			'playlists.playlistName' => 'Playlist Name',
			'playlists.enterPlaylistName' => 'Enter playlist name',
			'playlists.delete' => 'Delete Playlist',
			'playlists.removeItem' => 'Remove from Playlist',
			'playlists.smartPlaylist' => 'Smart Playlist',
			'playlists.itemCount' => ({required Object count}) => '${count} items',
			'playlists.oneItem' => '1 item',
			'playlists.emptyPlaylist' => 'This playlist is empty',
			'playlists.deleteConfirm' => 'Delete Playlist?',
			'playlists.deleteMessage' => ({required Object name}) => 'Are you sure you want to delete "${name}"?',
			'playlists.created' => 'Playlist created',
			'playlists.deleted' => 'Playlist deleted',
			'playlists.itemAdded' => 'Added to playlist',
			'playlists.itemRemoved' => 'Removed from playlist',
			'playlists.selectPlaylist' => 'Select Playlist',
			'playlists.searchPlaylists' => 'Search playlists...',
			'playlists.errorCreating' => 'Failed to create playlist',
			'playlists.errorDeleting' => 'Failed to delete playlist',
			'playlists.errorLoading' => 'Failed to load playlists',
			'playlists.errorAdding' => 'Failed to add to playlist',
			'playlists.errorReordering' => 'Failed to reorder playlist item',
			'playlists.errorRemoving' => 'Failed to remove from playlist',
			'music.goToAlbum' => 'Go to album',
			'music.goToArtist' => 'Go to artist',
			'music.instantMix' => 'Instant Mix',
			'music.playNext' => 'Play next',
			'music.addToQueue' => 'Add to queue',
			'music.discNumber' => ({required Object n}) => 'Disc ${n}',
			'music.trackCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} track', other: '${n} tracks', ), 
			'music.nowPlaying' => 'Now Playing',
			'music.playingFrom' => ({required Object title}) => 'Playing from ${title}',
			'music.queue' => 'Queue',
			'music.clearQueue' => 'Clear queue',
			'music.lyrics' => 'Lyrics',
			'music.noLyrics' => 'No lyrics available',
			'music.sleepTimer' => 'Sleep timer',
			'music.sleepTimerEndOfTrack' => 'End of track',
			'music.sleepTimerMinutes' => ({required Object n}) => '${n} minutes',
			'music.stopPlayback' => 'Stop playback',
			'music.previousTrack' => 'Previous track',
			'music.nextTrack' => 'Next track',
			'music.repeat' => 'Repeat',
			'music.repeatAll' => 'Repeat all',
			'music.repeatOne' => 'Repeat one',
			'music.instantMixNoServer' => 'No server is available for an instant mix',
			'music.instantMixFailed' => 'Failed to load the instant mix',
			'music.instantMixEmpty' => 'The instant mix came back with no tracks',
			'music.noAudioUrl' => ({required Object track}) => 'No audio URL is available for ${track}',
			'music.discography.singlesAndEps' => 'Singles & EPs',
			'music.discography.live' => 'Live',
			'music.discography.compilations' => 'Compilations',
			'watchTogether.title' => 'Watch Together',
			'watchTogether.description' => 'Watch content in sync with friends and family',
			'watchTogether.createRoom' => 'Create Room',
			'watchTogether.creatingRoom' => 'Creating room...',
			'watchTogether.joinRoom' => 'Join Room',
			'watchTogether.joiningRoom' => 'Joining room...',
			'watchTogether.connecting' => 'Connecting...',
			'watchTogether.relayPublic' => 'Rooms use the public Open Watch Party relays.',
			'watchTogether.relayCustom' => ({required Object url}) => 'Rooms use your relay at ${url}.',
			'watchTogether.recentRooms' => 'Recent Rooms',
			'watchTogether.roomActions' => 'Room actions',
			'watchTogether.renameRoom' => 'Rename Room',
			'watchTogether.removeRoom' => 'Remove',
			'watchTogether.enterRoomCode' => 'Enter the 6-character code from the host.',
			'watchTogether.roomCode' => 'Room Code',
			'watchTogether.paste' => 'Paste',
			'watchTogether.noCodeInClipboard' => 'The clipboard doesn\'t contain a room code',
			'watchTogether.copyCode' => 'Copy Code',
			'watchTogether.codeCopied' => 'Room code copied',
			'watchTogether.shareInvite' => 'Share Invite',
			'watchTogether.inviteCopied' => 'Invite copied. Paste it into a message.',
			'watchTogether.inviteMessage' => ({required Object code}) => 'Join my Watch Together room in PlenTV: open Watch Together, choose Join Room and enter ${code}.',
			'watchTogether.openSessionControls' => 'Open Watch Together session controls',
			'watchTogether.reconnecting' => 'Reconnecting...',
			'watchTogether.reconnectingDescription' => 'The connection dropped. You rejoin the room automatically.',
			'watchTogether.connected' => 'Connected',
			'watchTogether.disconnected' => 'Disconnected',
			'watchTogether.youAreHost' => 'You are the host',
			'watchTogether.hostedBy' => ({required Object name}) => 'Hosted by ${name}',
			'watchTogether.hostControlsPlayback' => 'Host controls playback',
			'watchTogether.anyoneCanControl' => 'Anyone can control playback',
			'watchTogether.roomLocked' => 'Room locked',
			'watchTogether.nowPlaying' => 'Now Playing',
			'watchTogether.nothingPlaying' => 'Nothing playing',
			'watchTogether.nothingPlayingHost' => 'Play something from any library to share it with the room.',
			'watchTogether.nothingPlayingGuest' => 'When the host plays something, it opens here.',
			'watchTogether.notShareable' => 'This video has no catalogue match, so only people with access to the same server can play it.',
			'watchTogether.searching' => 'Looking for this video in your libraries...',
			'watchTogether.yourCopy' => 'Your copy',
			'watchTogether.sharingYourCopy' => 'You\'re sharing your copy',
			'watchTogether.playingOtherLength' => ({required Object difference}) => 'Playing your copy, ${difference}',
			'watchTogether.mismatchTitle' => 'Your Copy Is a Different Length',
			'watchTogether.mismatchDescription' => ({required Object difference}) => 'Your closest copy is ${difference} than the room\'s video. It may be another cut or version.',
			'watchTogether.playAnyway' => 'Play Anyway',
			'watchTogether.chooseAnotherCopy' => 'Choose Another Copy',
			'watchTogether.dontPlay' => 'Don\'t Play',
			'watchTogether.unavailableTitle' => 'You don\'t have this video',
			'watchTogether.unavailableDescription' => 'PlenTV couldn\'t find it in your libraries. Pick a copy yourself or search again.',
			'watchTogether.chooseCopy' => 'Choose a Copy',
			'watchTogether.searchAgain' => 'Search Again',
			'watchTogether.noCandidates' => 'No copies found in your libraries.',
			'watchTogether.choiceFailed' => 'Couldn\'t play this copy for the room',
			'watchTogether.lengthLonger' => ({required Object duration}) => '${duration} longer',
			'watchTogether.lengthShorter' => ({required Object duration}) => '${duration} shorter',
			'watchTogether.lengthSame' => 'Same length',
			'watchTogether.lengthUnknown' => 'Length unknown',
			'watchTogether.joinCurrentPlayback' => 'Join Current Playback',
			'watchTogether.joinCurrentPlaybackDescription' => 'Jump back into what the host is currently watching',
			'watchTogether.stopMedia' => 'Stop Video for Everyone',
			'watchTogether.syncOffset' => 'Sync Offset',
			'watchTogether.syncOffsetDescription' => 'Shift your video if it runs ahead of or behind the room.',
			'watchTogether.offsetHint' => ({required Object difference}) => 'Your copy is ${difference} than the room\'s video.',
			'watchTogether.applyDifference' => ({required Object offset}) => 'Use ${offset}',
			'watchTogether.offsetMinusSecond' => '-1 s',
			'watchTogether.offsetMinusTenth' => '-100 ms',
			'watchTogether.offsetPlusTenth' => '+100 ms',
			'watchTogether.offsetPlusSecond' => '+1 s',
			'watchTogether.participants' => 'Participants',
			'watchTogether.participantCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} participant', other: '${n} participants', ), 
			'watchTogether.hostBadge' => 'HOST',
			'watchTogether.nameYou' => ({required Object name}) => '${name} (You)',
			'watchTogether.playerIdle' => 'Idle',
			'watchTogether.playerLoading' => 'Loading',
			'watchTogether.playerReady' => 'Ready',
			'watchTogether.playerBuffering' => 'Buffering',
			'watchTogether.matchSearching' => 'Searching',
			'watchTogether.matchMatched' => 'Has the video',
			'watchTogether.matchMismatched' => 'Different length',
			'watchTogether.matchUnavailable' => 'Doesn\'t have the video',
			'watchTogether.participantOffset' => ({required Object offset}) => 'Offset ${offset}',
			_ => null,
		} ?? switch (path) {
			'watchTogether.makeHost' => 'Make host',
			'watchTogether.makeHostQuestion' => 'Transfer host?',
			'watchTogether.makeHostConfirm' => ({required Object name}) => '${name} will control playback and drive the session for everyone.',
			'watchTogether.transfer' => 'Transfer',
			'watchTogether.removeParticipant' => 'Remove from Room',
			'watchTogether.removeParticipantQuestion' => ({required Object name}) => 'Remove ${name}?',
			'watchTogether.removeParticipantConfirm' => ({required Object name}) => '${name} leaves the room. They can join again with the code unless you lock the room.',
			'watchTogether.remove' => 'Remove',
			'watchTogether.roomSettings' => 'Room Settings',
			'watchTogether.letEveryoneControl' => 'Let Everyone Control Playback',
			'watchTogether.lockRoom' => 'Lock Room',
			'watchTogether.lockRoomDescription' => 'Nobody new can join',
			'watchTogether.leaveRoom' => 'Leave Room',
			'watchTogether.leaveRoomQuestion' => 'Leave Room?',
			'watchTogether.leaveRoomConfirm' => 'You can join again with the room code.',
			'watchTogether.leave' => 'Leave',
			'watchTogether.endRoom' => 'End Room',
			'watchTogether.endRoomQuestion' => 'End Room?',
			'watchTogether.endRoomConfirm' => 'This ends the room for everyone.',
			'watchTogether.end' => 'End',
			'watchTogether.playBlockedTitle' => 'Playback didn\'t start',
			'watchTogether.playBlockedDescription' => 'Press play to start watching with the room.',
			'watchTogether.notices.pressedPlay' => ({required Object name}) => '${name} pressed play',
			'watchTogether.notices.playbackStarted' => 'Playback started',
			'watchTogether.notices.paused' => ({required Object name}) => '${name} paused',
			'watchTogether.notices.playbackPaused' => 'Playback paused',
			'watchTogether.notices.jumpedTo' => ({required Object name, required Object position}) => '${name} jumped to ${position}',
			'watchTogether.notices.roomJumpedTo' => ({required Object position}) => 'Jumped to ${position}',
			'watchTogether.notices.changedSpeed' => ({required Object name, required Object speed}) => '${name} set the speed to ${speed}',
			'watchTogether.notices.speedChanged' => ({required Object speed}) => 'Speed set to ${speed}',
			'watchTogether.notices.startedMedia' => ({required Object name, required Object title}) => '${name} started ${title}',
			'watchTogether.notices.mediaStarted' => ({required Object title}) => 'Now playing ${title}',
			'watchTogether.notices.stoppedMedia' => ({required Object name}) => '${name} stopped the video',
			'watchTogether.notices.mediaStopped' => 'The video stopped',
			'watchTogether.notices.waitingFor' => ({required Object name}) => 'Waiting for ${name}...',
			'watchTogether.notices.waitingForSomeone' => 'Waiting for someone to catch up...',
			'watchTogether.notices.finished' => 'Finished',
			'watchTogether.notices.hostChangedTo' => ({required Object name}) => '${name} is now the host',
			'watchTogether.notices.youAreNowHost' => 'You are now the host',
			'watchTogether.notices.joined' => ({required Object name}) => '${name} joined',
			'watchTogether.notices.left' => ({required Object name}) => '${name} left',
			'watchTogether.notices.controlRefused' => 'Only the host can control playback',
			'watchTogether.notices.searchFailed' => 'Some servers couldn\'t be searched for the room\'s video',
			'watchTogether.notices.playBlocked' => 'Press play to start',
			'watchTogether.notices.shareFailed' => 'Couldn\'t share this video with the room',
			'watchTogether.notices.downloadNotShared' => 'Downloads aren\'t shared with the room while their server is offline',
			'watchTogether.notices.openFailed' => 'Couldn\'t open the room\'s video',
			'watchTogether.ended.ended' => 'The host ended the room',
			'watchTogether.ended.kicked' => 'You were removed from the room',
			'watchTogether.ended.expired' => 'The room expired',
			'watchTogether.ended.replaced' => 'You joined this room on another device',
			'watchTogether.ended.lost' => 'Lost the connection to the room',
			'watchTogether.errors.invalidCode' => 'That isn\'t a room code. Codes have 6 letters and digits, without 0, 1, I, L or O.',
			'watchTogether.errors.roomNotFound' => 'No room has that code. It may have ended.',
			'watchTogether.errors.roomFull' => 'That room is full.',
			'watchTogether.errors.roomLocked' => 'The host locked that room.',
			'watchTogether.errors.relayFull' => 'Watch Together is busy right now. Try again later.',
			'watchTogether.errors.unreachable' => 'Couldn\'t reach the Watch Together relay. Check your connection.',
			'watchTogether.errors.rateLimited' => 'Too many attempts. Wait a moment and try again.',
			'watchTogether.errors.clientBlocked' => 'This version of PlenTV can\'t use the relay. Update the app.',
			'watchTogether.errors.forbidden' => 'Only the host can do that.',
			'watchTogether.errors.notInRoom' => 'You\'re not in a room.',
			'watchTogether.errors.alreadyInRoom' => 'You\'re already in a room.',
			'watchTogether.errors.resumeFailed' => 'Couldn\'t rejoin the room.',
			'watchTogether.errors.unsupported' => 'The relay doesn\'t support this.',
			'watchTogether.errors.generic' => 'Something went wrong. Try again.',
			'watchTogether.untitledEpisode' => ({required Object number}) => 'Episode ${number}',
			'downloads.title' => 'Downloads',
			'downloads.manage' => 'Manage',
			'downloads.tvShows' => 'TV Shows',
			'downloads.movies' => 'Movies',
			'downloads.music' => 'Music',
			'downloads.tracksQueued' => ({required Object count}) => '${count} tracks queued for download',
			'downloads.noDownloads' => 'No downloads yet',
			'downloads.noDownloadsDescription' => 'Downloaded content will appear here for offline viewing',
			'downloads.downloadNow' => 'Download',
			'downloads.deleteDownload' => 'Delete download',
			'downloads.retryDownload' => 'Retry download',
			'downloads.downloadQueued' => 'Download queued',
			'downloads.downloadResumed' => 'Download resumed',
			'downloads.serverErrorBitrate' => 'Server error: file may exceed the remote bitrate limit',
			'downloads.storageFull' => 'Downloads stopped to protect available storage. Free some space or choose another download location, then retry.',
			'downloads.storageUnavailable' => 'Downloads stopped because available storage could not be checked. Check the download location, then retry.',
			'downloads.episodesQueued' => ({required Object count}) => '${count} episodes queued for download',
			'downloads.downloadDeleted' => 'Download deleted',
			'downloads.deleteConfirm' => ({required Object title}) => 'Delete "${title}" from this device?',
			'downloads.deleteCollectionDownloads' => 'Delete downloads',
			'downloads.deleteCollectionDownloadsConfirm' => ({required Object title}) => 'Delete every download in "${title}" from this device?',
			'downloads.collectionDownloadsDeleted' => 'Downloads deleted',
			'downloads.cancelledDownloadTitle' => 'Canceled Download',
			'downloads.cancelledDownloadMessage' => 'This download was canceled. What would you like to do?',
			'downloads.allEpisodesAlreadyDownloaded' => 'All episodes already downloaded',
			'downloads.resumeDownload' => 'Resume download',
			'downloads.cancelledDownload' => 'Canceled download',
			'downloads.syncingFile' => ({required Object file, required Object status}) => '${file} (syncing ${status})',
			'downloads.downloadedFileClickToComplete' => ({required Object file}) => 'Downloaded ${file} - Click to complete',
			'downloads.partialDownloadClickToComplete' => 'Partially downloaded - Click to complete',
			'downloads.deleting' => 'Deleting...',
			'downloads.deletingWithProgress' => ({required Object title, required Object current, required Object total}) => 'Deleting ${title}... (${current} of ${total})',
			'downloads.queuedTooltip' => 'Queued',
			'downloads.queuedFilesTooltip' => ({required Object files}) => 'Queued ${files}',
			'downloads.downloadingTooltip' => 'Downloading...',
			'downloads.downloadingFilesTooltip' => ({required Object files}) => 'Downloading ${files}',
			'downloads.noDownloadsTree' => 'No downloads',
			'downloads.pauseAll' => 'Pause all',
			'downloads.resumeAll' => 'Resume all',
			'downloads.retryAll' => 'Retry all',
			'downloads.retryFailed' => 'Retry failed downloads',
			'downloads.retryServerGone' => 'That server is no longer connected — re-add it to retry this download.',
			'downloads.resumeServerGone' => 'That server is no longer connected — re-add it to resume this download.',
			'downloads.retrySkippedNoServer' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 download couldn\'t be retried — its server is no longer connected. Re-add the server to retry it.', other: '${n} downloads couldn\'t be retried — their servers are no longer connected. Re-add the servers to retry them.', ), 
			'downloads.deleteAll' => 'Delete all',
			'downloads.selectVersion' => 'Select Version',
			'downloads.allEpisodes' => 'All episodes',
			'downloads.unwatchedOnly' => 'Unwatched only',
			'downloads.nextNUnwatched' => ({required Object count}) => 'Next ${count} unwatched',
			'downloads.customAmount' => 'Custom amount...',
			'downloads.includeSpecials' => 'Include Specials',
			'downloads.howManyEpisodes' => 'How many episodes?',
			'downloads.invalidEpisodeCount' => 'Enter a valid episode count.',
			'downloads.keepSynced' => 'Keep synced',
			'downloads.downloadOnce' => 'Download once',
			'downloads.keepNUnwatched' => ({required Object count}) => 'Keep ${count} unwatched',
			'downloads.editSyncRule' => 'Edit sync rule',
			'downloads.removeSyncRule' => 'Remove sync rule',
			'downloads.removeSyncRuleConfirm' => ({required Object title}) => 'Stop syncing "${title}"? Downloaded episodes will be kept.',
			'downloads.removeListSyncRuleConfirm' => ({required Object title}) => 'Stop syncing "${title}"?',
			'downloads.deleteSyncRuleDownloads' => 'Also delete associated downloads',
			'downloads.deleteSyncRuleDownloadsDescription' => 'Downloads used by another sync rule or profile will be kept.',
			'downloads.syncRuleCreated' => ({required Object count}) => 'Sync rule created — keeping ${count} unwatched episodes',
			'downloads.syncRuleUpdated' => 'Sync rule updated',
			'downloads.syncRuleRemoved' => 'Sync rule removed',
			'downloads.syncRuleAndDownloadsRemoved' => 'Sync rule and associated downloads removed',
			'downloads.syncRuleCleanupBusy' => 'Sync rules are currently updating. Try again in a moment.',
			'downloads.syncRuleCleanupUnavailable' => 'Associated downloads could not be identified safely. Reconnect the server and try again, or remove the rule without deleting downloads.',
			'downloads.syncedNewEpisodes' => ({required Object count, required Object title}) => 'Synced ${count} new episodes for ${title}',
			'downloads.activeSyncRules' => 'Sync rules',
			'downloads.noSyncRules' => 'No sync rules',
			'downloads.manageSyncRule' => 'Manage sync',
			'downloads.editEpisodeCount' => 'Episode count',
			'downloads.editSyncFilter' => 'Sync filter',
			'downloads.syncAllItems' => 'Syncing all items',
			'downloads.syncUnwatchedItems' => 'Syncing unwatched items',
			'downloads.syncRuleServerContext' => ({required Object server, required Object status}) => 'Server: ${server} • ${status}',
			'downloads.syncRuleAvailable' => 'Available',
			'downloads.syncRuleOffline' => 'Offline',
			'downloads.syncRuleSignInRequired' => 'Sign in required',
			'downloads.syncRuleAccessDenied' => 'Access denied',
			'downloads.syncRuleNotAvailableForProfile' => 'Not available for current profile',
			'downloads.syncRuleUnknownServer' => 'Unknown server',
			'downloads.syncRuleListCreated' => 'Sync rule created',
			'downloads.backgroundWarning.bannerBlocked' => 'Downloads will stop when you leave the app',
			'downloads.backgroundWarning.bannerDegraded' => 'Background downloads may be limited',
			'downloads.backgroundWarning.bannerAction' => 'Details',
			'downloads.backgroundWarning.sheetTitle' => 'Background downloads are blocked',
			'downloads.backgroundWarning.sheetTitleDegraded' => 'Background downloads may be limited',
			'downloads.backgroundWarning.sheetIntro' => 'Android is preventing PlenTV from downloading reliably in the background.',
			'downloads.backgroundWarning.sheetIntroDegraded' => 'Your device is limiting when PlenTV can download in the background.',
			'downloads.backgroundWarning.reasonBackgroundRestricted' => 'PlenTV\'s background usage is restricted. Set its battery or background usage to "Unrestricted".',
			'downloads.backgroundWarning.reasonStandbyRestricted' => 'Android has put PlenTV in a restricted standby state. Set its battery usage to "Unrestricted".',
			'downloads.backgroundWarning.reasonDownloadChannelBlocked' => 'Download notifications are turned off, so progress and controls may be unavailable.',
			'downloads.backgroundWarning.reasonNotificationsDisabled' => 'Notifications are turned off. On Android 13 or newer, they are required for long background downloads.',
			'downloads.backgroundWarning.reasonDataSaver' => 'Data Saver is on, which blocks background downloads on mobile data. Downloads should still run on Wi-Fi.',
			'downloads.backgroundWarning.reasonOemUnknown' => 'Downloads repeatedly stopped while PlenTV was in the background. Check PlenTV\'s battery or background usage settings.',
			'downloads.backgroundWarning.openSettings' => 'Open settings',
			'downloads.backgroundWarning.stillNotWorking' => 'Device-specific help',
			'downloads.backgroundWarning.stillNotWorkingDescription' => 'See steps for your device, or send a log from Settings › View Logs if the issue continues.',
			'downloads.backgroundWarning.dialogTitle' => 'Downloads may not finish',
			'downloads.backgroundWarning.dialogDownloadAnyway' => 'Download anyway',
			'downloads.backgroundWarning.dialogFixFirst' => 'Fix this first',
			'downloads.backgroundWarning.statusTile' => 'Background downloads',
			'downloads.backgroundWarning.statusOk' => 'Allowed to run in the background',
			'downloads.backgroundWarning.statusBlocked' => 'Blocked by system settings',
			'downloads.backgroundWarning.statusDegraded' => 'Limited by system settings',
			'downloads.backgroundWarning.statusUnknown' => 'Not checked yet',
			'downloads.backgroundWarning.settingsUnavailable' => 'Couldn\'t open system settings on this device',
			'downloads.backgroundWarning.linkUnavailable' => 'Couldn\'t open dontkillmyapp.com on this device',
			'downloads.options' => 'Downloads options',
			'downloads.groupings.library' => 'Library',
			'downloads.groupings.collections' => 'Collections',
			'downloads.unknownLibrary' => 'Unknown library',
			'downloads.unknownShow' => 'Unknown Show',
			'downloads.unknownSeason' => 'Unknown Season',
			'downloads.unknownAlbum' => 'Unknown Album',
			'downloads.completedOfTotal' => ({required Object completed, required Object total}) => '${completed}/${total} completed',
			'downloads.errorFileNotFound' => 'File not found (404)',
			'downloads.errorDownloadNotAllowed' => 'Download not allowed by the server (403)',
			'downloads.errorDownloadFailed' => 'Download failed',
			'downloads.errorDownloadFailedWithReason' => ({required Object reason}) => 'Download failed: ${reason}',
			'downloads.errorHttpStatus' => ({required Object status}) => 'Download failed (HTTP ${status})',
			'downloads.errorPostProcessing' => ({required Object reason}) => 'Post-processing failed: ${reason}',
			'downloads.reasonFileNotSaved' => 'the file could not be saved on this device',
			'downloads.reasonCannotResume' => 'the partial download could not be resumed',
			'downloads.pausedCannotResume' => 'Paused — this download restarted from the beginning instead of resuming',
			'downloads.reasonDeviceStorageFull' => 'this device is out of storage',
			'downloads.notificationDownloading' => 'Downloading...',
			'downloads.notificationComplete' => 'Download complete',
			'downloads.notificationPaused' => 'Download paused',
			'shaders.title' => 'Shaders',
			'shaders.noShaderDescription' => 'No video enhancement',
			'shaders.nvscalerDescription' => 'NVIDIA image scaling for sharper video',
			'shaders.artcnnVariantNeutral' => 'Neutral',
			'shaders.artcnnVariantDenoise' => 'Denoise',
			'shaders.artcnnVariantDenoiseSharpen' => 'Denoise + Sharpen',
			'shaders.qualityFast' => 'Fast',
			'shaders.qualityHQ' => 'High Quality',
			'shaders.mode' => 'Mode',
			'shaders.importShader' => 'Import Shader',
			'shaders.customShaderDescription' => 'Custom GLSL shader',
			'shaders.shaderImported' => 'Shader imported',
			'shaders.shaderImportFailed' => 'Failed to import shader',
			'shaders.deleteShader' => 'Delete Shader',
			'shaders.deleteShaderConfirm' => ({required Object name}) => 'Delete "${name}"?',
			'companionRemote.title' => 'Companion Remote',
			'companionRemote.connectedTo' => ({required Object name}) => 'Connected to ${name}',
			'companionRemote.unknownDevice' => 'Unknown Device',
			'companionRemote.session.startingServer' => 'Starting remote server...',
			'companionRemote.session.hostAddress' => 'Host Address',
			'companionRemote.session.connected' => 'Connected',
			'companionRemote.session.serverRunning' => 'Remote server active',
			'companionRemote.session.serverStopped' => 'Remote server stopped',
			'companionRemote.session.serverRunningDescription' => 'Mobile devices on your network can connect to this app',
			'companionRemote.session.serverStoppedDescription' => 'Start the server to allow mobile devices to connect',
			'companionRemote.session.usePhoneToControl' => 'Use your mobile device to control this app',
			'companionRemote.session.startServer' => 'Start Server',
			'companionRemote.session.stopServer' => 'Stop Server',
			'companionRemote.session.minimize' => 'Minimize',
			'companionRemote.session.manualAddressHint' => 'Manual connection address:',
			'companionRemote.pairing.discoveryDescription' => 'PlenTV devices with the same Plex account appear here',
			'companionRemote.pairing.hostAddressHint' => '192.168.1.100:48632',
			'companionRemote.pairing.connecting' => 'Connecting...',
			'companionRemote.pairing.searchingForDevices' => 'Looking for devices...',
			'companionRemote.pairing.noDevicesFound' => 'No devices found on your network',
			'companionRemote.pairing.noDevicesHint' => 'Open PlenTV on desktop and use the same Wi-Fi',
			'companionRemote.pairing.availableDevices' => 'Available Devices',
			'companionRemote.pairing.manualConnection' => 'Manual Connection',
			'companionRemote.pairing.cryptoInitFailed' => 'Couldn\'t start secure connection. Sign in to Plex first.',
			'companionRemote.pairing.validationHostRequired' => 'Please enter host address',
			'companionRemote.pairing.validationHostFormat' => 'Format must be IP:port (e.g., 192.168.1.100:48632)',
			'companionRemote.pairing.connectionTimedOut' => 'Connection timed out. Use the same network on both devices.',
			'companionRemote.pairing.sessionNotFound' => 'Device not found. Make sure PlenTV is running on the host.',
			'companionRemote.pairing.authFailed' => 'Authentication failed. Both devices need the same Plex account.',
			'companionRemote.pairing.failedToConnect' => ({required Object error}) => 'Failed to connect: ${error}',
			'companionRemote.remote.disconnectConfirm' => 'Do you want to disconnect from the remote session?',
			'companionRemote.remote.reconnecting' => 'Reconnecting...',
			'companionRemote.remote.attemptOf' => ({required Object current}) => 'Attempt ${current} of 5',
			'companionRemote.remote.retryNow' => 'Retry Now',
			'companionRemote.remote.tabRemote' => 'Remote',
			'companionRemote.remote.tabPlay' => 'Play',
			'companionRemote.remote.tabMore' => 'More',
			'companionRemote.remote.menu' => 'Menu',
			'companionRemote.remote.tabNavigation' => 'Tab Navigation',
			'companionRemote.remote.tabDiscover' => 'Discover',
			'companionRemote.remote.tabLibraries' => 'Libraries',
			'companionRemote.remote.tabSearch' => 'Search',
			'companionRemote.remote.tabDownloads' => 'Downloads',
			'companionRemote.remote.tabSettings' => 'Settings',
			'companionRemote.remote.previous' => 'Previous',
			'companionRemote.remote.playPause' => 'Play/Pause',
			'companionRemote.remote.next' => 'Next',
			'companionRemote.remote.seekBack' => 'Seek Back',
			'companionRemote.remote.stop' => 'Stop',
			'companionRemote.remote.seekForward' => 'Seek Fwd',
			'companionRemote.remote.volume' => 'Volume',
			'companionRemote.remote.volumeDown' => 'Down',
			'companionRemote.remote.volumeUp' => 'Up',
			'companionRemote.remote.fullscreen' => 'Fullscreen',
			'companionRemote.remote.subtitles' => 'Subtitles',
			'companionRemote.remote.audio' => 'Audio',
			'companionRemote.remote.searchHint' => 'Search on desktop...',
			'companionRemote.errors.noNetworkInterface' => 'No network interface found',
			'companionRemote.errors.authenticationFailed' => 'Authentication failed',
			'companionRemote.errors.serverStartFailed' => ({required Object error}) => 'Failed to start remote server: ${error}',
			'companionRemote.errors.commandFailed' => ({required Object error}) => 'Failed to send remote command: ${error}',
			'companionRemote.errors.joinTimedOut' => 'Timed out joining session',
			'companionRemote.errors.failedToConnectAnyAddress' => 'Failed to connect to any address',
			'companionRemote.errors.connectionLostAfterAttempts' => ({required Object attempts}) => 'Connection lost after ${attempts} attempts',
			'companionRemote.errors.connectionLost' => 'Connection lost',
			'companionRemote.closedBeforeAuth' => 'The connection closed before authentication',
			'videoSettings.playbackSpeed' => 'Playback Speed',
			'videoSettings.normalSpeed' => 'Normal',
			'videoSettings.sleepTimerActive' => ({required Object duration}) => 'Active (${duration})',
			'videoSettings.zoom' => 'Zoom',
			'videoSettings.sleepTimer' => 'Sleep Timer',
			'videoSettings.audioSync' => 'Audio Sync',
			'videoSettings.subtitleSync' => 'Subtitle Sync',
			'videoSettings.hdr' => 'HDR',
			'videoSettings.hdrUnsupported' => 'HDR isn\'t available here — this desktop compositor or video output can\'t carry it.',
			'videoSettings.hdrToneMapping' => 'HDR Tone Mapping',
			'videoSettings.hdrToneMappingCompositor' => 'Compositor',
			'videoSettings.hdrToneMappingCompositorDescription' => 'Pass the source\'s HDR metadata through and let the desktop compositor map it.',
			'videoSettings.hdrToneMappingPlayer' => 'Player',
			'videoSettings.hdrToneMappingPlayerDescription' => 'Map to the display\'s peak brightness in the player, then tell the compositor the result.',
			'videoSettings.hdrToneMappingFailed' => 'Couldn\'t change HDR tone mapping — the previous mode is still active.',
			'videoSettings.audioOutput' => 'Audio Output',
			'videoSettings.performanceOverlay' => 'Performance Overlay',
			'videoSettings.audioOutputDolbyAtmos' => 'Dolby Atmos',
			'videoSettings.audioOutputDolbyAudio' => 'Dolby Audio',
			'videoSettings.audioOutputSurround' => 'Surround',
			'videoSettings.audioOutputSpatial' => 'Spatial Audio',
			'videoSettings.audioOutputStereo' => 'Stereo',
			'videoSettings.audioNormalization' => 'Normalize Loudness',
			'videoSettings.audioNormalizationDisablesPassthrough' => 'Decodes audio to PCM; passthrough is off while this is on',
			'performanceOverlay.color' => 'Color',
			'performanceOverlay.performance' => 'Performance',
			'performanceOverlay.buffer' => 'Buffer',
			'performanceOverlay.app' => 'App',
			'performanceOverlay.decoder' => 'Decoder',
			'performanceOverlay.rawDecoder' => 'Raw Decoder',
			'performanceOverlay.tunneling' => 'Tunneling',
			'performanceOverlay.passthrough' => 'Passthrough',
			'performanceOverlay.aspect' => 'Aspect',
			'performanceOverlay.rotation' => 'Rotation',
			'performanceOverlay.dvSource' => 'DV Source',
			'performanceOverlay.dvPath' => 'DV Path',
			'performanceOverlay.dvRouteDecoder' => 'Dolby Vision decoder',
			'performanceOverlay.dvRouteDecoderP81' => 'Dolby Vision decoder (P7→8.1)',
			'performanceOverlay.dvRouteBaseLayer' => 'Base layer',
			'performanceOverlay.dvRouteBaseLayerHdr10' => 'HDR10 base layer',
			'performanceOverlay.dvRouteBaseLayerHlg' => 'HLG base layer',
			'performanceOverlay.dvRouteBaseLayerSdr' => 'SDR base layer',
			'performanceOverlay.dvRouteReshaped' => 'RPU reshaped (gpu-next)',
			'performanceOverlay.p7Conversion' => 'P7 Conv',
			'performanceOverlay.sampleRate' => 'Sample Rate',
			'performanceOverlay.pixelFormat' => 'Pixel Fmt',
			'performanceOverlay.hwFormat' => 'HW Fmt',
			'performanceOverlay.matrix' => 'Matrix',
			'performanceOverlay.primaries' => 'Primaries',
			'performanceOverlay.transfer' => 'Transfer',
			'performanceOverlay.renderFps' => 'Render FPS',
			'performanceOverlay.displayFps' => 'Display FPS',
			'performanceOverlay.avSync' => 'A/V Sync',
			'performanceOverlay.dropped' => 'Dropped',
			'performanceOverlay.dvRpus' => 'DV RPUs',
			'performanceOverlay.dvRpuAverage' => 'DV RPU Avg',
			'performanceOverlay.dvSampleAverage' => 'DV Sample Avg',
			'performanceOverlay.maxLuma' => 'Max Luma',
			'performanceOverlay.minLuma' => 'Min Luma',
			'performanceOverlay.maxCll' => 'MaxCLL',
			'performanceOverlay.maxFall' => 'MaxFALL',
			'performanceOverlay.cacheUsed' => 'Cache Used',
			'performanceOverlay.cacheLimit' => 'Cache Limit',
			'performanceOverlay.speed' => 'Speed',
			'performanceOverlay.player' => 'Player',
			'performanceOverlay.playMethod' => 'Play Method',
			'performanceOverlay.memory' => 'Memory',
			'performanceOverlay.uiFps' => 'UI FPS',
			'performanceOverlay.fps' => 'FPS',
			'performanceOverlay.decoderAndroidHw' => 'Android HW',
			'performanceOverlay.decoderNvidiaHw' => 'NVIDIA HW',
			'performanceOverlay.decoderQualcommHw' => 'Qualcomm HW',
			'performanceOverlay.decoderMediatekHw' => 'MediaTek HW',
			'performanceOverlay.decoderExynosHw' => 'Exynos HW',
			'performanceOverlay.decoderSoftware' => 'Software',
			'performanceOverlay.decoderHardware' => 'Hardware',
			'performanceOverlay.tunnelingActive' => 'Active',
			'performanceOverlay.dvRpuFailed' => ({required Object converted, required Object failures}) => '${converted} (${failures} failed)',
			'externalPlayer.title' => 'External Player',
			'externalPlayer.useExternalPlayer' => 'Use External Player',
			'externalPlayer.useExternalPlayerDescription' => 'Open videos in another app',
			'externalPlayer.selectPlayer' => 'Select Player',
			'externalPlayer.customPlayers' => 'Custom Players',
			'externalPlayer.systemDefault' => 'System Default',
			'externalPlayer.addCustomPlayer' => 'Add Custom Player',
			'externalPlayer.playerName' => 'Player Name',
			'externalPlayer.playerNameHint' => 'My Player',
			'externalPlayer.playerNameRequired' => 'Enter a name',
			'externalPlayer.playerValueRequired' => 'Enter a value',
			'externalPlayer.playerCommand' => 'Command',
			'externalPlayer.playerPackage' => 'Package Name',
			'externalPlayer.playerUrlScheme' => 'URL Scheme',
			'externalPlayer.off' => 'Off',
			'externalPlayer.launchFailed' => 'Failed to open external player',
			'externalPlayer.appNotInstalled' => ({required Object name}) => '${name} is not installed',
			'externalPlayer.playInExternalPlayer' => 'Play in External Player',
			'metadataEdit.editMetadata' => 'Edit...',
			'metadataEdit.screenTitle' => 'Edit Metadata',
			'metadataEdit.basicInfo' => 'Basic Info',
			'metadataEdit.artwork' => 'Artwork',
			'metadataEdit.advancedSettings' => 'Advanced Settings',
			'metadataEdit.title' => 'Title',
			'metadataEdit.sortTitle' => 'Sort Title',
			'metadataEdit.originalTitle' => 'Original Title',
			'metadataEdit.releaseDate' => 'Release Date',
			'metadataEdit.contentRating' => 'Content Rating',
			'metadataEdit.studio' => 'Studio',
			'metadataEdit.tagline' => 'Tagline',
			'metadataEdit.summary' => 'Summary',
			'metadataEdit.poster' => 'Poster',
			'metadataEdit.background' => 'Background',
			'metadataEdit.logo' => 'Logo',
			'metadataEdit.squareArt' => 'Square Art',
			'metadataEdit.selectPoster' => 'Select Poster',
			'metadataEdit.selectBackground' => 'Select Background',
			'metadataEdit.selectLogo' => 'Select Logo',
			'metadataEdit.selectSquareArt' => 'Select Square Art',
			'metadataEdit.fromUrl' => 'From URL',
			'metadataEdit.uploadFile' => 'Upload File',
			'metadataEdit.enterImageUrl' => 'Enter image URL',
			'metadataEdit.imageUrl' => 'Image URL',
			'metadataEdit.metadataUpdated' => 'Metadata updated',
			'metadataEdit.metadataUpdateFailed' => 'Failed to update metadata',
			'metadataEdit.artworkUpdated' => 'Artwork updated',
			'metadataEdit.artworkUpdateFailed' => 'Failed to update artwork',
			'metadataEdit.noArtworkAvailable' => 'No artwork available',
			'metadataEdit.artworkOption' => ({required Object index}) => 'Artwork option ${index}',
			'metadataEdit.selectedArtworkOption' => ({required Object index}) => 'Artwork option ${index}, selected',
			'metadataEdit.notSet' => 'Not set',
			'metadataEdit.libraryDefault' => 'Library default',
			'metadataEdit.accountDefault' => 'Account default',
			'metadataEdit.seriesDefault' => 'Series default',
			'metadataEdit.episodeSorting' => 'Episode Sorting',
			'metadataEdit.oldestFirst' => 'Oldest first',
			'metadataEdit.newestFirst' => 'Newest first',
			'metadataEdit.keep' => 'Keep',
			'metadataEdit.allEpisodes' => 'All episodes',
			'metadataEdit.latestEpisodes' => ({required Object count}) => '${count} latest episodes',
			'metadataEdit.latestEpisode' => 'Latest episode',
			'metadataEdit.episodesAddedPastDays' => ({required Object count}) => 'Episodes added in the past ${count} days',
			'metadataEdit.deleteAfterPlaying' => 'Delete Episodes After Playing',
			'metadataEdit.never' => 'Never',
			'metadataEdit.afterADay' => 'After a day',
			'metadataEdit.afterAWeek' => 'After a week',
			'metadataEdit.afterAMonth' => 'After a month',
			'metadataEdit.onNextRefresh' => 'On next refresh',
			'metadataEdit.seasons' => 'Seasons',
			'metadataEdit.show' => 'Show',
			'metadataEdit.hide' => 'Hide',
			'metadataEdit.episodeOrdering' => 'Episode Ordering',
			'metadataEdit.tmdbAiring' => 'The Movie Database (Aired)',
			'metadataEdit.tvdbAiring' => 'TheTVDB (Aired)',
			'metadataEdit.tvdbAbsolute' => 'TheTVDB (Absolute)',
			'metadataEdit.metadataLanguage' => 'Metadata Language',
			'metadataEdit.useOriginalTitle' => 'Use Original Title',
			'metadataEdit.preferredAudioLanguage' => 'Preferred Audio Language',
			'metadataEdit.preferredSubtitleLanguage' => 'Preferred Subtitle Language',
			'metadataEdit.subtitleMode' => 'Auto-Select Subtitle Mode',
			'metadataEdit.manuallySelected' => 'Manually selected',
			'metadataEdit.shownWithForeignAudio' => 'Shown with foreign audio',
			'metadataEdit.alwaysEnabled' => 'Always enabled',
			'metadataEdit.tags' => 'Tags',
			'metadataEdit.addTag' => 'Add tag',
			'metadataEdit.genre' => 'Genre',
			'metadataEdit.director' => 'Director',
			'metadataEdit.writer' => 'Writer',
			'metadataEdit.producer' => 'Producer',
			'metadataEdit.country' => 'Country',
			'metadataEdit.collection' => 'Collection',
			'metadataEdit.label' => 'Label',
			'metadataEdit.quickTag' => 'Quick Tag...',
			'matchScreen.match' => 'Match...',
			'matchScreen.fixMatch' => 'Fix Match...',
			'matchScreen.unmatch' => 'Unmatch',
			'matchScreen.unmatchConfirm' => 'Clear this match? Plex treats it as unmatched until rematched.',
			'matchScreen.unmatchSuccess' => 'Item unmatched',
			'matchScreen.unmatchFailed' => 'Failed to unmatch item',
			'matchScreen.matchApplied' => 'Match applied',
			'matchScreen.matchFailed' => 'Failed to apply match',
			'matchScreen.titleHint' => 'Title',
			'matchScreen.yearHint' => 'Year',
			'matchScreen.search' => 'Search',
			'matchScreen.noMatchesFound' => 'No matches found',
			'serverTasks.title' => 'Server Tasks',
			'serverTasks.failedToLoad' => 'Failed to load tasks',
			'serverTasks.noTasks' => 'No tasks running',
			'seerr.title' => 'Seerr',
			'seerr.connectTitle' => 'Connect Seerr',
			'seerr.serverUrl' => 'Server URL',
			'seerr.serverUrlHelper' => 'The address of your Seerr instance',
			'seerr.checkServer' => 'Continue',
			'seerr.signInWithJellyfin' => 'Sign in with Jellyfin',
			'seerr.signInWithEmby' => 'Sign in with Emby',
			'seerr.signInWithLocal' => 'Use a local account',
			'seerr.email' => 'Email',
			'seerr.noSignInMethods' => 'This Seerr instance offers no sign-in method PlenTV supports.',
			'seerr.instance' => 'Instance',
			'seerr.disconnectConfirm' => 'Disconnect Seerr?',
			'seerr.disconnectConfirmBody' => 'PlenTV will forget this Seerr instance. Reconnect any time.',
			'seerr.request' => 'Request',
			'seerr.request4k' => 'Request in 4K',
			'seerr.seasons' => 'Seasons',
			'seerr.allSeasons' => 'All seasons',
			'seerr.advancedOptions' => 'Advanced',
			'seerr.destinationServer' => 'Destination server',
			'seerr.qualityProfile' => 'Quality profile',
			'seerr.rootFolder' => 'Root folder',
			'seerr.languageProfile' => 'Language profile',
			'seerr.tags' => 'Tags',
			'seerr.noTags' => 'No tags',
			'seerr.defaultOption' => ({required Object name}) => '${name} (Default)',
			'seerr.animeNote' => 'This series is an anime.',
			'seerr.requestSubmitted' => 'Request submitted',
			'seerr.requestFailed' => ({required Object error}) => 'Request failed: ${error}',
			'seerr.requestsLoadFailed' => 'Couldn\'t load request options',
			'seerr.nothingToRequest' => 'Everything is already available or requested.',
			'seerr.statusAvailable' => 'Available',
			'seerr.statusPartiallyAvailable' => 'Partially available',
			'seerr.statusRequested' => 'Requested',
			'seerr.statusProcessing' => 'Processing',
			'seerr.statusBlocklisted' => 'Blocklisted',
			'seerr.couldNotReach' => ({required Object url, required Object error}) => 'Could not reach ${url}: ${error}',
			'seerr.noInstanceAtUrl' => ({required Object url, required Object status}) => 'No Seerr instance at ${url} (HTTP ${status})',
			'seerr.behindAuthProxy' => 'An authenticating reverse proxy (SSO or HTTP auth) answered instead of Seerr. PlenTV cannot sign in through it: let Seerr\'s /api/v1 path bypass the proxy for this app, or use an address that reaches Seerr directly.',
			'seerr.invalidUrl' => 'Enter a server address like https://seerr.example.com',
			'seerr.quickConnectUnsupported' => 'This Seerr instance does not support Quick Connect. It needs Seerr 3.4 or newer.',
			'seerr.notInitialized' => 'This Seerr instance has not completed first-run setup',
			'seerr.noPlexTokenForReauth' => 'No Plex token is available to sign in again',
			'seerr.noStoredCredentials' => 'No stored credentials are available to sign in again',
			'seerr.signInRejected' => 'Sign-in was rejected',
			'seerr.noSessionCookie' => 'Seerr did not issue a session cookie',
			'seerr.freshCookieRejected' => 'Seerr rejected the new session cookie',
			'seerr.noUserInformation' => 'Seerr did not return user information',
			_ => null,
		} ?? switch (path) {
			'seerr.sessionRejectedAfterReauth' => 'The session was rejected after signing in again',
			'seerr.permissionDenied' => 'Seerr denied this action: your account no longer has the required permission',
			'seerr.permissionRevoked' => 'You no longer have permission to request this',
			'services.title' => 'Services',
			'services.hubSubtitle' => 'Sync watch progress and request new titles.',
			'services.integrations' => 'Integrations',
			'services.notConnected' => 'Not connected',
			'services.connectedAs' => ({required Object username}) => 'Connected as @${username}',
			'services.connected' => 'Connected',
			'services.scrobble' => 'Track progress automatically',
			'services.scrobbleDescription' => 'Update your list when you finish an episode or movie.',
			'services.disconnectConfirm' => ({required Object service}) => 'Disconnect ${service}?',
			'services.disconnectConfirmBody' => ({required Object service}) => 'PlenTV will stop updating ${service}. Reconnect any time.',
			'services.connectFailed' => ({required Object service}) => 'Couldn\'t connect to ${service}. Try again.',
			'services.names.seerr' => 'Seerr',
			'services.names.mdblist' => 'MDBList',
			'services.deviceCode.title' => ({required Object service}) => 'Activate PlenTV on ${service}',
			'services.deviceCode.instructions' => 'Scan the QR code, or visit the address below and enter this code:',
			'services.deviceCode.openToActivate' => ({required Object service}) => 'Open ${service} to activate',
			'services.deviceCode.copyCode' => 'Copy activation code',
			'services.deviceCode.waitingForAuthorization' => 'Waiting for authorization…',
			'services.deviceCode.codeCopied' => 'Code copied',
			'services.pendingAuth.copyUrl' => 'Copy sign-in URL',
			'services.pendingAuth.urlCopied' => 'URL copied',
			'services.libraryFilter.title' => 'Library filter',
			'services.libraryFilter.subtitleAllSyncing' => 'Syncing all libraries',
			'services.libraryFilter.subtitleNoneSyncing' => 'Nothing syncing',
			'services.libraryFilter.subtitleBlocked' => ({required Object count}) => '${count} blocked',
			'services.libraryFilter.subtitleAllowed' => ({required Object count}) => '${count} allowed',
			'services.libraryFilter.mode' => 'Filter mode',
			'services.libraryFilter.modeBlacklist' => 'Blacklist',
			'services.libraryFilter.modeWhitelist' => 'Whitelist',
			'services.libraryFilter.modeHintBlacklist' => 'Sync every library except the ones checked below.',
			'services.libraryFilter.modeHintWhitelist' => 'Sync only the libraries checked below.',
			'services.libraryFilter.libraries' => 'Libraries',
			'services.libraryFilter.noLibraries' => 'No libraries available',
			'addServer.addMediaBrowserTitle' => ({required Object product}) => 'Add ${product} server',
			'addServer.serverUrls' => 'Server URLs',
			'addServer.serverUrlsHelper' => 'Multiple URLs allowed, separated by commas.',
			'addServer.findServer' => 'Find server',
			'addServer.searchingLocalMediaBrowserServers' => ({required Object product}) => 'Looking for local ${product} servers...',
			'addServer.localMediaBrowserServers' => ({required Object product}) => 'Local ${product} servers',
			'addServer.username' => 'Username',
			'addServer.password' => 'Password',
			'addServer.signIn' => 'Sign in',
			'addServer.change' => 'Change',
			'addServer.required' => 'Required',
			'addServer.couldNotReachServer' => ({required Object error}) => 'Could not reach the server: ${error}',
			'addServer.signInFailed' => ({required Object error}) => 'Sign-in failed: ${error}',
			'addServer.quickConnectFailed' => ({required Object error}) => 'Quick Connect failed: ${error}',
			'addServer.addPlexTitle' => 'Sign in with Plex',
			'addServer.pinExpired' => 'PIN expired before sign-in. Please try again.',
			'addServer.failedToRegisterAccount' => ({required Object error}) => 'Failed to register account: ${error}',
			'addServer.enterMediaBrowserUrlError' => ({required Object product}) => 'Enter your ${product} server URL',
			'addServer.addConnectionTitle' => 'Add connection',
			'addServer.addConnectionTitleScoped' => ({required Object name}) => 'Add to ${name}',
			'addServer.signInWithPlexCard' => 'Sign in with Plex',
			'addServer.signInWithPlexCardSubtitle' => 'Authorize this device. Shared servers are added.',
			'addServer.signInWithPlexCardSubtitleScoped' => 'Authorize a Plex account. Home users become profiles.',
			'addServer.connectToMediaBrowserCard' => ({required Object product}) => 'Connect to ${product}',
			'addServer.connectToMediaBrowserCardSubtitle' => 'Enter your server URL, username, and password.',
			'addServer.connectToMediaBrowserCardSubtitleScoped' => ({required Object product, required Object name}) => 'Sign in to your ${product} server. Binds to ${name}.',
			'addServer.borrowFromAnotherProfile' => 'Borrow from another profile',
			'addServer.borrowFromAnotherProfileSubtitle' => 'Reuse another profile\'s connection. PIN-protected profiles require a PIN.',
			'addServer.invalidCredentials' => 'Invalid username or password',
			'addServer.authResponseNotJson' => 'The authentication response was not valid JSON',
			'addServer.authResponseIncomplete' => 'The sign-in response from the server was incomplete',
			'addServer.quickConnectRejected' => 'Quick Connect was rejected by the server',
			'addServer.quickConnectNotJson' => 'The Quick Connect response was not valid JSON',
			'addServer.quickConnectMissingFields' => 'The Quick Connect response is missing a code or secret',
			'addServer.quickConnectPollRejected' => 'Quick Connect polling was rejected by the server',
			'addServer.serverTimedOut' => 'The server did not respond in time',
			'addServer.responseNotJson' => 'The server response was not valid JSON',
			'addServer.responseMissingIdentity' => ({required Object product}) => 'The response is missing an ID or server name — is this a ${product} server?',
			'addServer.probeFailed' => ({required Object error}) => 'Could not reach the server: ${error}',
			'addServer.enterAtLeastOneUrl' => ({required Object product}) => 'Enter at least one ${product} server URL',
			'addServer.noReachableServer' => ({required Object product}) => 'No reachable ${product} server was found',
			'addServer.urlsPointToDifferentServers' => ({required Object product}) => 'These URLs point to different ${product} servers',
			'addServer.urlDoesNotMatchServer' => ({required Object product}) => 'This URL does not match the ${product} server',
			'addServer.redirectUnsupported' => 'The server redirected to an unsupported URL',
			'addServer.redirectDifferentHost' => ({required Object product}) => 'The server redirected to a different host. Enter the final ${product} URL directly.',
			'addServer.redirectInsecure' => 'The server redirected from HTTPS to an insecure URL',
			'addServer.redirectUnsupportedEnterFinal' => ({required Object product}) => 'The server redirected to an unsupported URL. Enter the final ${product} URL directly.',
			'addServer.addM3uTitle' => 'Add M3U playlist',
			'addServer.addXtreamTitle' => 'Add Xtream Codes',
			'addServer.connectToM3uCard' => 'Connect to M3U',
			'addServer.connectToM3uCardSubtitle' => 'Import a playlist URL.',
			'addServer.connectToXtreamCard' => 'Connect to Xtream Codes',
			'addServer.connectToXtreamCardSubtitle' => 'Enter your server URL, username, and password.',
			'addServer.libraryName' => 'Library name',
			'addServer.libraryNameHelper' => 'This name becomes the library\'s name.',
			'addServer.playlistUrl' => 'Playlist URL',
			'addServer.epgUrl' => 'EPG URL (optional)',
			'addServer.serverUrl' => 'Server URL',
			'addServer.m3uProbeFailed' => 'Could not load that playlist. Check the URL and try again.',
			'addServer.m3uPlaylistEmpty' => 'That playlist has no channels.',
			'addServer.m3uInvalidUrl' => 'Enter a valid playlist URL starting with http:// or https://.',
			'addServer.xtreamProbeFailed' => 'Could not sign in to that Xtream server. Check the server URL, username, and password.',
			'addServer.duplicateConnectionTitle' => 'Connection already exists',
			'addServer.duplicateConnectionMessage' => ({required Object name, required Object addedDate}) => 'You already have a connection to this server (\'${name}\', added ${addedDate}). Update it with these details, or add a separate one?',
			'addServer.duplicateUpdateExisting' => 'Update existing',
			'addServer.duplicateAddSeparate' => 'Add separate',
			'addServer.tunnelStillStarting' => 'The VPN tunnel is still starting. Please wait a moment and try again.',
			'addServer.addIptv' => 'Add',
			'deepLinks.invalid' => 'This PlenTV link isn\'t valid.',
			'deepLinks.profileNotFound' => ({required Object profile}) => 'No profile matches "${profile}".',
			'deepLinks.serverUnavailable' => 'Couldn\'t reach the server for this link.',
			'deepLinks.notFound' => 'Couldn\'t find this title in your libraries.',
			'deepLinks.unsupportedItem' => 'This link can\'t be played.',
			'deepLinks.noLiveTv' => 'No Live TV server is available for this link.',
			'deepLinks.channelNotFound' => ({required Object channel}) => 'Couldn\'t find channel "${channel}".',
			'deepLinks.showLink' => 'Show link',
			'deepLinks.showProfileLink' => 'Show profile link',
			'deepLinks.dialogTitle' => 'Link',
			'deepLinks.showHint' => 'Opening this link plays the next episode. Add &mode=shuffle to play the show on shuffle.',
			'deepLinks.movieHint' => 'Opening this link plays the movie.',
			'deepLinks.episodeHint' => 'Opening this link plays this episode.',
			'deepLinks.profileHint' => 'Opening this link switches to this profile.',
			'deepLinks.openAsProfile' => ({required Object name}) => 'Open as ${name}',
			'deepLinks.copy' => 'Copy',
			'deepLinks.copied' => 'Link copied',
			'iptv.title' => 'IPTV',
			'iptv.favorites.title' => 'IPTV favourites',
			'iptv.favorites.liveTv' => 'Live TV',
			'iptv.favorites.movies' => 'Movies',
			'iptv.favorites.tvSeries' => 'TV / Series',
			'iptv.favorites.empty' => 'Nothing favourited yet',
			'iptv.favorites.emptyHint' => 'Tap the heart on a channel, movie or show to keep it here.',
			'iptv.favorites.channelUnavailable' => 'That channel is no longer available',
			'iptv.settingsDescription' => 'Playlists, channel groups, guide and catch-up',
			'iptv.intro' => 'IPTV live TV lives in the Live TV tab. Movies and series live in the Library. Xtream guide data comes from the provider; for M3U, set the EPG URL when you add the playlist.',
			'iptv.connections' => 'Connections',
			'iptv.addConnection' => 'Add IPTV connection',
			'iptv.addConnectionDescription' => 'Add an M3U playlist or Xtream Codes account',
			'iptv.noConnections' => 'No IPTV connections yet',
			'iptv.noConnectionsHint' => 'Add an M3U playlist or Xtream Codes account to watch live TV.',
			'iptv.removeConnectionTitle' => 'Remove this connection?',
			'iptv.removeConnectionMessage' => ({required Object name, required Object addedDate}) => 'Remove \'${name}\' (added ${addedDate})? Its Live TV channels, movies, series and guide will be gone from every profile, and its downloads will be removed.',
			'iptv.removeConnectionOtherKeepsWorking' => ({required Object name}) => 'The other \'${name}\' connection will keep working.',
			'iptv.removeConnectionLastIptv' => 'Live TV will be empty until you add a service again.',
			'iptv.removeConnectionButton' => 'Remove connection',
			'iptv.removeConnectionBlockedPlaying' => 'Stop playback before removing this connection.',
			'iptv.removeConnectionRemoved' => ({required Object name}) => '\'${name}\' removed.',
			'iptv.removeConnectionFailed' => ({required Object name}) => 'Couldn\'t remove \'${name}\' — try again.',
			'iptv.removeConnectionProgressTitle' => ({required Object name}) => 'Removing \'${name}\'',
			'iptv.removeConnectionProgressStopping' => 'Stopping the service…',
			'iptv.removeConnectionProgressRemoving' => 'Removing the connection…',
			'iptv.removeConnectionProgressSearch' => 'Clearing search…',
			'iptv.removeConnectionProgressCatalog' => 'Clearing saved catalog…',
			'iptv.removeConnectionProgressGuide' => 'Clearing guide…',
			'iptv.removeConnectionProgressFavorites' => 'Clearing favorites…',
			'iptv.removeConnectionProgressDownloads' => 'Releasing downloads…',
			'iptv.sessionExpired' => 'Session expired',
			'iptv.categoriesOff' => ({required Object count}) => '${count} categories off',
			'iptv.categoriesAllOn' => 'All categories on',
			'iptv.playlist' => 'Playlist',
			'iptv.refreshPlaylists' => 'Refresh playlists',
			'iptv.refreshPlaylistsDescription' => 'Re-fetch channels, movies and series from your providers',
			'iptv.refreshDone' => 'Playlists refreshed',
			'iptv.catalogSyncInterval' => 'Catalog sync interval',
			'iptv.catalogSyncWeekly' => 'Once a week',
			'iptv.backgroundSync' => 'Background sync',
			'iptv.backgroundSyncNever' => 'Never run',
			'iptv.backgroundSyncLastRun' => ({required Object date}) => 'Last run ${date}',
			'iptv.backgroundSyncAllSynced' => 'All catalogs synced',
			'iptv.backgroundSyncPartial' => ({required Object synced, required Object failed}) => '${synced} synced · ${failed} failed',
			'iptv.backgroundSyncSkippedPlaying' => 'Skipped — a stream was playing',
			'iptv.backgroundSyncSkippedRunning' => 'Skipped — a sync was already running',
			'iptv.backgroundSyncSkippedLoad' => 'Skipped — connections could not be read',
			'iptv.epgPartialFeedWillResume' => 'Partial feed download — will resume on next reload',
			'iptv.epgFeedProgressNoTotal' => ({required Object received}) => 'Downloading feed — ${received} received…',
			'iptv.epgFeedProgressWithTotal' => ({required Object received, required Object total, required Object percent}) => 'Downloading feed — ${received} of ${total} (${percent}%)',
			'iptv.catalogRedownloadConfirmTitle' => 'Re-download the whole catalog?',
			'iptv.catalogRedownloadConfirmCellular' => 'Switching catalog mode downloads the full catalog again — about 1.5 GB on mobile data. You will see progress for each part, and you can cancel.',
			'iptv.catalogRedownloadConfirm' => 'Switching catalog mode downloads the full catalog again — about 1.5 GB. You will see progress for each part, and you can cancel.',
			'iptv.catalogRedownloadConfirmAction' => 'Re-download',
			'iptv.panelUnreachableTitle' => ({required Object name}) => '${name}: panel unreachable on this network',
			'iptv.panelUnreachableBody' => ({required Object when, required Object network}) => 'Skipped the health check since ${when} — the panel did not answer on ${network}. It will be tried again automatically after 24 hours, or tap Retry to try now.',
			'iptv.lowEndMode' => 'Low-end mode',
			'iptv.lowEndModeOn' => 'On — tap to restore your previous settings.',
			'iptv.lowEndModeOff' => 'Applies the low-end defaults in one tap: Low RAM catalog, 1-day guide, reduced effects.',
			'iptv.lastSyncFailedNoAnswer' => 'Last sync failed — the panel did not answer.',
			'iptv.lastSyncFailedError' => 'Last sync failed — the panel returned an error.',
			'iptv.survivalSyncNote' => 'On this low-memory device the catalog only syncs when you tap Sync now, so it can be out of date.',
			'iptv.syncSkippedLowMemory' => 'skipped — low-memory device',
			'iptv.syncDeferredSeries' => 'Series follows shortly',
			'iptv.syncSkippedStorageFull' => 'Storage full',
			'iptv.syncSkippedStorageFullDetail' => 'Sync skipped — storage almost full. Free some space and it will run at the next scheduled time.',
			'iptv.backgroundSyncMeteredDeferred' => 'Sync incomplete — will finish on Wi-Fi',
			'iptv.largeDownloadsWifiOnly' => 'Wi-Fi only for large downloads',
			'iptv.largeDownloadsWifiOnlyDescription' => 'Large downloads (guide feed, catalog sync) wait for Wi-Fi instead of using mobile data',
			'iptv.pauseDownloadsWhileWatching' => 'Pause downloads while watching',
			'iptv.pauseDownloadsWhileWatchingDescription' => 'IPTV downloads pause while a stream is playing and carry on when it stops. Off means downloads keep running while you watch',
			'iptv.downloadRunTimeout' => 'Download run timeout',
			'iptv.downloadRunTimeoutDescription' => ({required Object minutes}) => 'One download run may transfer for ${minutes} minutes before it pauses and picks up where it left off. Longer runs need fewer pauses on slow connections; a change applies to downloads started after it',
			'iptv.downloadRunTimeoutMinutes' => ({required Object minutes}) => '${minutes} minutes',
			'iptv.backgroundSyncNoConnections' => 'No IPTV connections',
			'iptv.catalogSyncNow' => 'Sync catalog now',
			'iptv.catalogSyncNowDescription' => 'Download all titles for movies, TV and channels now',
			'iptv.catalogSyncTitle' => 'Refreshing Trex details',
			'iptv.catalogSyncLive' => 'Live TV',
			'iptv.catalogSyncMovies' => 'Movies',
			'iptv.catalogSyncSeries' => 'TV / Series',
			'iptv.catalogSyncDone' => 'Catalog synced',
			'iptv.catalogSyncFailed' => 'Catalog sync failed',
			'iptv.catalogSyncWaiting' => 'Waiting for the sync already running…',
			'iptv.catalogSyncProgressOf' => ({required Object received, required Object total}) => '${received} of ${total}',
			'iptv.catalogSyncProgressUnknown' => ({required Object received}) => '${received} received',
			'iptv.catalogMode' => 'Catalog mode',
			'iptv.catalogModeLowRam' => 'Low RAM',
			'iptv.catalogModeLowRamDescription' => 'Uses less memory and a smaller cache file. Only the categories you have turned on are stored.',
			'iptv.catalogModeInstantSearch' => 'Instant search',
			'iptv.catalogModeInstantSearchDescription' => 'Uses more memory and a larger cache file. The whole catalog is stored, so search is instant and un-hiding a category needs no refresh.',
			'iptv.catalogModeNoConnections' => 'Mode saved. It will apply the next time a catalog syncs.',
			'iptv.catalogCacheSize' => 'IPTV cache size',
			'iptv.catalogCacheEmpty' => 'No catalog downloaded yet',
			'iptv.catalogSyncing' => 'Catalog syncing…',
			'iptv.catalogColdHint' => ({required Object types}) => '${types} not synced yet — hit Enter to search online',
			'iptv.catalogUpdated' => ({required Object channels, required Object movies, required Object series, required Object date}) => 'Catalog: ${channels} channels · ${movies} movies · ${series} series · updated ${date}',
			'iptv.guideAndCatchUp' => 'Guide & catch-up',
			'iptv.showCatchUpBadge' => 'Show catch-up badge',
			'iptv.showCatchUpBadgeDescription' => 'Show a badge on channels that offer catch-up TV. Applies when the guide reloads.',
			'iptv.player' => 'Player',
			'iptv.playerSettings' => 'Player settings',
			'iptv.playerSettingsDescription' => 'Decoder, external player and playback options',
			'iptv.epgSection' => 'EPG / TV guide',
			'iptv.epgDaysToLoad' => 'Days to load',
			'iptv.epgDaysCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} day', other: '${n} days', ), 
			'iptv.epgUpdateInterval' => 'Update interval',
			'iptv.epgHoursCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Every ${n} hour', other: 'Every ${n} hours', ), 
			'iptv.epgManualOnly' => 'Manual only',
			'iptv.epgPastDays' => 'Past days to keep',
			'iptv.epgPastDaysNone' => 'None',
			'iptv.epgUpdateOnStart' => 'Update on app start',
			'iptv.epgUpdateOnStartDescription' => 'Refresh the guide when the app starts',
			'iptv.epgTimeOffset' => 'Time offset',
			'iptv.epgNoOffset' => 'No offset',
			'iptv.epgOffsetMinutes' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} minute', other: '${n} minutes', ), 
			'iptv.epgUpdateNow' => 'Update now',
			'iptv.epgUpdateNowDescription' => 'Refresh the guide right away',
			'iptv.epgClearGuide' => 'Clear guide',
			'iptv.epgClearGuideDescription' => 'Delete the downloaded guide data',
			'iptv.epgLastUpdated' => 'Last updated',
			'iptv.epgGuideCounts' => 'Guide contents',
			'iptv.epgGuideCountsEmpty' => 'No guide loaded yet',
			'iptv.epgNeverUpdated' => 'Never',
			'iptv.epgLastAttemptLine' => ({required Object stamp}) => 'Last attempt: ${stamp}',
			'iptv.epgUpdated' => 'Guide updated',
			'iptv.epgCleared' => 'Guide cleared',
			'iptv.epgSourcesTitle' => 'EPG sources',
			'iptv.epgSourcesDescription' => 'External guide sources for this connection. The provider guide comes first; added sources fill the gaps.',
			'iptv.epgSourcesHint' => 'Two sources is usually enough — every source is downloaded and parsed in full.',
			'iptv.epgProviderSource' => 'Provider guide',
			'iptv.epgAddSource' => 'Add source',
			'iptv.epgAddSourceTitle' => 'Add EPG source',
			'iptv.epgAddSourceUrlLabel' => 'XMLTV URL',
			'iptv.epgAddSourceUrlHint' => 'https://example.com/epg.xml',
			'iptv.epgAddSourceNameLabel' => 'Name',
			'iptv.epgAddSourceNameHint' => 'My EPG',
			'iptv.epgSourceDelete' => 'Delete source',
			'iptv.epgSourceDeleteConfirm' => ({required Object name}) => 'Delete ${name}? Channels assigned to it go back to automatic matching.',
			'iptv.epgSourceMoveUp' => 'Move up',
			'iptv.epgSourceMoveDown' => 'Move down',
			'iptv.epgSourceStatusUpToDate' => 'Up to date',
			'iptv.epgSourceStatusNeedsRefresh' => 'Needs refresh',
			'iptv.epgSourceStatusFailed' => 'Failed',
			'iptv.epgSourceStatusDisabled' => 'Disabled',
			'iptv.epgSourceStatusNeverFetched' => 'Never fetched',
			'iptv.epgSourceStatusDetail' => ({required Object programs, required Object channels}) => '${programs} programmes · ${channels} channels',
			'iptv.epgAddedSourcesFirst' => 'Added sources take precedence',
			'iptv.epgAddedSourcesFirstDescription' => 'Added sources are tried before the provider guide',
			'iptv.epgTimeShift' => 'Time shift',
			'iptv.epgReloadTvDetails' => 'Reload TV details',
			'iptv.epgReloadTvDetailsDescription' => 'Re-fetch the channel list and the guide, and report what loaded',
			'iptv.epgReloadTvDetailsResult' => ({required Object channels, required Object withGuide, required Object withoutGuide}) => '${channels} channels · ${withGuide} matched from the provider feed · ${withoutGuide} without a feed match',
			'iptv.epgReloadFeedRefreshingBackground' => 'The guide is still downloading the latest programmes in the background — the counts above are from the guide you already had, and the new programmes will appear when the download finishes',
			'iptv.epgUpdateNowDownloading' => 'Downloading the latest programmes…',
			'iptv.epgUpdateNowDownloadingBytes' => ({required Object detail}) => 'Downloading the latest programmes… ${detail}',
			'iptv.epgUpdateNowDownloadFinished' => 'Download finished — the new programmes will appear when the guide reloads',
			'iptv.epgReloadMatchBreakdown' => ({required Object manual, required Object tvgId, required Object name, required Object loose, required Object affiliate, required Object national, required Object word}) => 'Match breakdown — manual: ${manual}, tvg-id: ${tvgId}, name: ${name}, loose name: ${loose}, affiliate guess: ${affiliate}, national guess: ${national}, word guess: ${word}',
			'iptv.epgReloadUnmatchedBreakdown' => ({required Object ambiguous, required Object foreign, required Object noTvgId, required Object tvgIdNotInFeed, required Object matchedButNoProgrammes}) => 'No match — ambiguous: ${ambiguous}, foreign: ${foreign}, no tvg-id: ${noTvgId}, tvg-id not in feed: ${tvgIdNotInFeed}, matched but no programmes: ${matchedButNoProgrammes}',
			'iptv.epgReloadFeedSample' => ({required Object samples}) => 'Feed sample: ${samples}',
			'iptv.epgReloadUnmatchedSample' => ({required Object samples}) => 'Unmatched sample: ${samples}',
			'iptv.epgReloadEpgChannelIds' => ({required Object withId, required Object total}) => '${withId} of ${total} live channels carry a non-empty epg_channel_id',
			'iptv.epgReloadFeedStats' => ({required Object source, required Object channels, required Object withProgrammes, required Object parsed, required Object retained}) => '${source}: ${channels} feed channels (${withProgrammes} with programmes), ${parsed} programmes before the window filter, ${retained} kept',
			'iptv.epgReloadNoProgrammesSplit' => ({required Object declared, required Object outsideWindow}) => 'Matched but no programmes — feed declares the channel but schedules nothing: ${declared}; programmes exist outside the window: ${outsideWindow}',
			'iptv.epgReloadAllChannels' => ({required Object withGuide, required Object total}) => 'All channels (including hidden): ${withGuide} of ${total} matched from the provider feed',
			'iptv.epgReloadFeedDownload' => ({required Object source, required Object detail}) => '${source} download: ${detail}',
			'iptv.epgReloadGuideCoverageSample' => ({required Object withPrograms, required Object sampled, required Object scopeLabel, required Object shortEpg, required Object feed, required Object mixed, required Object none, required Object notFetched}) => 'Guide rows already showing programmes before this reload: ${withPrograms} of ${sampled} ${scopeLabel} (short guide: ${shortEpg} · feed: ${feed} · mixed: ${mixed} · no data: ${none} · never fetched: ${notFetched})',
			'iptv.epgReloadGuideCoverageScopeVisible' => 'sampled rows on screen',
			'iptv.epgReloadGuideCoverageScopeMatched' => 'matched channels',
			'iptv.epgReloadGuideCoverageScopeGuideOrder' => 'rows in guide order — guide not opened',
			'iptv.epgReloadGuideCoverageNotOpened' => 'Guide not opened at Reload — short-EPG coverage unknown (rows fill in as you open the guide)',
			'iptv.epgReloadCheckGained' => ({required Object gained, required Object inFeed}) => 'Playlist check: gained ${gained} guide IDs (${inFeed} of those are in the guide)',
			'iptv.epgReloadCheckNoGain' => 'Playlist check: the playlist adds no guide IDs',
			'iptv.epgReloadCheckFailed' => ({required Object reason}) => 'Playlist check failed: ${reason}',
			'iptv.epgReloadWindowSlideReady' => ({required Object count}) => 'Guide rows ready: ${count} channels',
			'iptv.epgReloadWindowSlideSkipped' => ({required Object reason}) => 'Guide rows will fill in as you scroll (slide skipped: ${reason})',
			'iptv.epgReloadWindowSlideReasonStoreUnavailable' => 'store not built yet',
			'iptv.epgReloadWindowSlideReasonSlideFailed' => 'slide failed',
			'iptv.epgSourceDownloadDetail' => ({required Object detail}) => 'Download: ${detail}',
			'iptv.epgM3uTvgIdCheck' => 'Check M3U guide IDs',
			'iptv.epgM3uTvgIdCheckDescription' => 'One-time check: fetch the provider\'s playlist once and see how many channels without a guide ID gain one from it — and how many of those IDs are in the guide',
			'iptv.epgM3uTvgIdResult' => ({required Object checked, required Object noId, required Object gained, required Object inFeed}) => '${checked} channels checked · ${noId} without a guide ID · ${gained} gain one from the playlist · ${inFeed} of those are in the guide',
			'iptv.epgM3uTvgIdSample' => ({required Object samples}) => 'Examples: ${samples}',
			'iptv.epgM3uTvgIdFeedNotLoaded' => 'The guide feed was not loaded, so the in-guide count could not be checked — reload the TV details first',
			'iptv.epgM3uTvgIdFailed' => ({required Object reason}) => 'The playlist check failed: ${reason}',
			'iptv.epgM3uTvgIdApply' => 'Apply these guide IDs',
			'iptv.epgM3uTvgIdApplyNote' => ({required Object gained}) => 'Applying gives ${gained} channels a guide ID, then reloads the guide so they can match',
			'iptv.epgM3uTvgIdApplied' => ({required Object applied}) => 'Applied ${applied} guide IDs — reloading the guide…',
			'iptv.epgM3uTvgIdAppliedSkipped' => ({required Object applied, required Object skipped}) => 'Applied ${applied} guide IDs — ${skipped} kept their hand-assigned guide ID — reloading the guide…',
			'iptv.epgM3uTvgIdNoGain' => 'The playlist carries no guide IDs the feed doesn\'t already have',
			'iptv.epgM3uTvgIdStalled' => ({required Object received, required Object kept}) => 'the playlist download stalled — ${received} received, ${kept} kept, tap the check again to resume from there',
			'iptv.epgM3uTvgIdUnreachable' => 'the playlist could not be reached — check the connection and try again',
			'iptv.epgM3uTvgIdParseTimedOut' => 'the playlist downloaded but reading it timed out — try again',
			'iptv.epgM3uTvgIdProgressWithTotal' => ({required Object received, required Object total, required Object percent}) => 'Downloading playlist — ${received} of ${total} (${percent}%)',
			'iptv.epgM3uTvgIdProgressNoTotal' => ({required Object received}) => 'Downloading playlist — ${received} received',
			'iptv.epgReloadChannelListFailed' => ({required Object reason}) => 'Channel list could not be re-fetched — ${reason}',
			'iptv.epgReloadUnexpectedFailure' => ({required Object reason}) => 'Reload failed unexpectedly — ${reason}',
			'iptv.epgFeedOutcomeLoaded' => ({required Object source, required Object matched, required Object channels}) => '${source}: loaded — ${matched} of ${channels} channels have guide data',
			'iptv.epgFeedOutcomeLoadedFeedOnly' => ({required Object source, required Object feedChannels}) => '${source}: loaded — ${feedChannels} channels in the feed',
			'iptv.epgFeedOutcomeLoadedNoMatch' => ({required Object source, required Object channels}) => '${source}: loaded, but matched none of your ${channels} channels',
			'iptv.epgFeedOutcomeLoadedEmpty' => ({required Object source}) => '${source}: loaded, but the feed is empty',
			'iptv.epgFeedOutcomeLoadedNoChannels' => ({required Object source}) => '${source}: loaded, but the feed contains no channels',
			'iptv.epgFeedOutcomeLoadedNoPrograms' => ({required Object source}) => '${source}: loaded, but the feed contains no programmes',
			'iptv.epgFeedOutcomeLoadedProgramsOutsideWindow' => ({required Object source, required Object parsed}) => '${source}: loaded, but all ${parsed} programmes fall outside the loaded window',
			'iptv.epgFeedOutcomeDenied' => ({required Object source}) => '${source}: the panel denied access (HTTP 403)',
			'iptv.epgFeedOutcomeNotAnswering' => ({required Object source}) => '${source}: the panel is not answering (timed out)',
			'iptv.epgFeedDeniedReason' => 'the panel denied access (HTTP 403)',
			'iptv.epgFeedNotAnsweringReason' => 'the panel is not answering (timed out)',
			'iptv.epgFeedOutcomeDeferred' => ({required Object source}) => '${source}: waiting — will load when playback stops',
			'iptv.epgFeedOutcomeSkippedFresh' => ({required Object source}) => '${source}: already fresh — guide loaded recently, no download needed',
			'iptv.epgFeedOutcomeFailed' => ({required Object source, required Object reason}) => '${source}: ${reason}',
			'iptv.epgGuideDenied' => 'The panel denied access — the guide couldn\'t load',
			'iptv.epgGuideNotAnswering' => 'The panel is not answering — the guide couldn\'t load',
			'iptv.epgGuideFailed' => 'The guide couldn\'t load',
			'iptv.epgGuideStale' => ({required Object date}) => 'Guide last updated ${date}',
			'iptv.seasonsFromDownloads' => 'Showing downloaded seasons — the panel refused access on this network',
			'iptv.refusedOnThisNetwork' => 'The panel refused access on this network — see Connection refusals in Settings',
			'iptv.epgNoGuideTitle' => 'Channels without guide',
			'iptv.epgNoGuideDescription' => 'Channels with no guide data. Tap Assign to pick a guide for a channel by hand.',
			'iptv.epgNoGuideEmpty' => 'Every channel has guide data',
			'iptv.epgNoGuideLoadFailed' => ({required Object reason}) => 'Could not load the channels without guide — ${reason}',
			'iptv.epgNoGuideReasonNoSource' => 'No guide source',
			'iptv.epgNoGuideReasonNoMatch' => 'No matching guide',
			'iptv.epgNoGuideReasonNoTvgId' => 'No channel ID',
			'iptv.epgNoGuideReasonTvgIdNotInFeed' => 'Channel ID not in the guide',
			'iptv.epgNoGuideReasonSourceFailed' => 'Guide source failed',
			'iptv.epgNoGuideReasonNotLoaded' => 'Guide not loaded yet',
			'iptv.epgNoGuideReasonAmbiguous' => 'Name matches more than one guide channel',
			'iptv.epgNoGuideReasonForeign' => 'Name matches only a guide channel from another country',
			'iptv.epgNoGuideReasonMatchedButNoPrograms' => 'Matched a guide channel, but it has no programmes in this window',
			'iptv.epgNoGuideReasonMatchedButNoProgramsDeclared' => 'Matched a guide channel, but the feed schedules nothing for it',
			'iptv.epgNoGuideReasonMatchedButNoProgramsOutsideWindow' => 'Matched a guide channel, but its programmes fall outside this window',
			'iptv.epgSourceShort' => 'Short EPG',
			'iptv.epgSourceFeed' => 'Feed',
			'iptv.epgSourceMixed' => 'Mixed',
			'iptv.epgSourceMixedDetail' => 'Short EPG + feed',
			'iptv.epgNoGuideCandidates' => ({required Object candidates}) => 'Candidates: ${candidates}',
			'iptv.epgNoGuideSearchHint' => 'Search channels',
			'iptv.epgNoGuideSearchCount' => ({required Object shown, required Object total}) => '${shown} of ${total} channels',
			'iptv.epgNoGuideReasonAll' => 'All reasons',
			'iptv.epgAssignTitle' => 'Assign EPG',
			'iptv.epgKeepLooseMatch' => 'Keep this guide for this channel',
			'iptv.epgAssignSearchHint' => 'Search guide channels',
			'iptv.epgAssignEmpty' => 'No guide channels match',
			'iptv.epgClearAssignment' => 'Clear assignment',
			'iptv.epgDetailsTitle' => 'EPG details',
			'iptv.epgDetailsSource' => 'Guide source',
			'iptv.epgDetailsGuideSource' => 'Guide data from',
			'iptv.epgDetailsMatchedId' => 'Matched guide channel',
			'iptv.epgDetailsMatchMethod' => 'Matched by',
			'iptv.epgDetailsPrograms' => 'Programmes',
			'iptv.epgDetailsProgramsCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} programme', other: '${n} programmes', ), 
			'iptv.epgDetailsLastFetch' => 'Last fetched',
			'iptv.epgDetailsNextFetch' => 'Next refresh',
			'iptv.epgDetailsWhyNoMatch' => 'Why no guide',
			'iptv.epgDetailsRefresh' => 'Refresh this channel',
			'iptv.epgMatchMethodTvgId' => 'Channel ID',
			'iptv.epgMatchMethodName' => 'Channel name',
			'iptv.epgMatchMethodManual' => 'Assigned by hand',
			'iptv.epgMatchMethodNameLoose' => 'Loose name match',
			'iptv.epgMatchMethodNameGuess' => 'Name (best guess)',
			'iptv.epgMatchMethodNameGuessAffiliate' => 'Name guess (affiliate)',
			'iptv.epgMatchMethodNameGuessNational' => 'Name guess (national feed)',
			'iptv.epgUpdateTime' => 'Update time',
			'iptv.epgUpdateTimeOff' => 'Off',
			'iptv.epgUpdateOnPlaylistChange' => 'Update when the channel list changes',
			'iptv.epgUpdateOnPlaylistChangeDescription' => 'Refresh the guide when the provider adds or removes channels',
			'iptv.epgSourceAdded' => 'EPG source added',
			'iptv.epgPresetSectionTitle' => 'Suggested guides',
			'iptv.epgPresetAdded' => ({required Object name}) => 'Added ${name}',
			'iptv.epgSourceDeleted' => 'EPG source deleted',
			'iptv.epgAssigned' => 'Guide assigned',
			'iptv.epgAssignmentCleared' => 'Assignment cleared',
			'iptv.xtreamSection' => 'Xtream Codes',
			'iptv.xtreamUserAgent' => 'Xtream User-Agent',
			'iptv.xtreamUserAgentPlayer' => 'Player (PlenTV)',
			'iptv.xtreamUserAgentVlc' => 'VLC',
			'iptv.xtreamUserAgentSmarters' => 'IPTVSmartersPro',
			'iptv.xtreamUserAgentBrowser' => 'Browser (Chrome)',
			'iptv.xtreamUserAgentCustom' => 'Custom',
			'iptv.xtreamUserAgentCustomTitle' => 'Custom User-Agent',
			'iptv.xtreamUserAgentCustomHint' => 'Tap to enter a User-Agent',
			'iptv.xtreamUserAgentCustomEmpty' => 'Enter a User-Agent first',
			'iptv.catalogDiagnosticsTitle' => 'Series catalog',
			'iptv.catalogDiagnosticsHint' => 'What this phone loaded from the series catalog — send a screenshot if TV search still finds nothing.',
			'iptv.catalogDiagnosticsLoading' => 'Loading catalog…',
			'iptv.catalogDiagnosticsFailed' => 'Could not load the catalog details.',
			'iptv.catalogDiagnosticsUnfilteredRows' => ({required Object count}) => 'Series loaded (all categories): ${count}',
			'iptv.catalogDiagnosticsCategoryCount' => ({required Object count}) => 'Series categories: ${count}',
			'iptv.catalogDiagnosticsPerCategory' => ({required Object category, required Object count}) => 'In ${category}: ${count}',
			'iptv.catalogDiagnosticsDisabledInitials' => ({required Object count}) => 'Category initials turned off: ${count}',
			'iptv.catalogDiagnosticsDisabledCategories' => ({required Object count}) => 'Categories turned off: ${count}',
			'iptv.guideCoverageTitle' => 'Guide coverage',
			'iptv.guideCoverageNone' => 'No guide data loaded yet — open Live TV and the guide fills this in.',
			'iptv.guideCoverageLine' => ({required Object percent, required Object withPrograms, required Object total}) => '${percent}% of guide channels have programmes (${withPrograms} of ${total})',
			'iptv.guideCoverageSplit' => ({required Object byId, required Object byName, required Object shortEpg, required Object none}) => 'From feed by channel id: ${byId} · by name: ${byName} · short guide: ${shortEpg} · no data: ${none}',
			'iptv.guideCoverageUnknown' => ({required Object count}) => '${count} from an older cache (source unknown)',
			'iptv.guideCoverageFeedIds' => ({required Object count}) => 'Feed lists ${count} channel ids',
			'iptv.lastSearchTitle' => 'Last search',
			'iptv.lastSearchNone' => 'No search yet — search for something, then check back here.',
			'iptv.lastSearchQuery' => ({required Object query, required Object totalMs, required Object scoped}) => '“${query}” · ${totalMs} ms${scoped}',
			'iptv.lastSearchScopedSuffix' => ' · scoped',
			'iptv.lastSearchSection' => ({required Object section, required Object returned, required Object loadRows, required Object loadMs, required Object source, required Object sweep, required Object partial, required Object hidden, required Object ms}) => '${section}: ${returned} found · load ${loadRows} rows in ${loadMs} ms (${source}) · sweep ${sweep} · partial ${partial} · hidden ${hidden} · ${ms} ms',
			'iptv.channelHidden' => ({required Object name}) => '${name} hidden',
			'iptv.hiddenChannelsTitle' => 'Hidden channels',
			'iptv.hiddenChannelsNone' => 'No hidden channels on this connection. Long-press a channel in the guide to hide it.',
			'iptv.hiddenChannelsCount' => ({required Object count}) => '${count} hidden',
			'iptv.unhideAll' => 'Unhide all',
			'iptv.lastSearchSectionLoadNeverLanded' => ({required Object section, required Object returned, required Object sweep, required Object partial, required Object hidden, required Object ms}) => '${section}: ${returned} found · load never landed · sweep ${sweep} · partial ${partial} · hidden ${hidden} · ${ms} ms',
			'iptv.lastSearchSectionSkipped' => ({required Object section}) => '${section}: skipped',
			'iptv.miniPlayerTitle' => 'Mini-player',
			'iptv.miniPlayerNone' => 'No tune yet — play a channel in Live TV, then check back here.',
			'iptv.miniPlayerChannel' => ({required Object channel, required Object backend}) => '${channel} · ${backend}',
			'iptv.miniPlayerRevealEvent' => ({required Object ms}) => 'First frame: restart event · ${ms} ms',
			'iptv.miniPlayerRevealLatch' => ({required Object ms}) => 'First frame: already rendered · ${ms} ms',
			'iptv.miniPlayerRevealWatchdog' => ({required Object ms}) => 'First frame: watchdog reveal after ${ms} ms — no frame was reported',
			'iptv.miniPlayerRevealNone' => 'First frame: not revealed yet',
			'iptv.miniPlayerRestartYes' => 'Restart seen: yes',
			'iptv.miniPlayerRestartNo' => 'Restart seen: no',
			'iptv.miniPlayerRectYes' => 'Video rect sent: yes',
			'iptv.miniPlayerRectNo' => 'Video rect sent: no',
			'iptv.miniPlayerRectValues' => ({required Object rect}) => 'Rect: ${rect}',
			'iptv.miniPlayerFailReason' => ({required Object reason}) => 'Could not start: ${reason}',
			'iptv.miniPlayerMissingRecording' => ({required Object programme, required Object channel}) => 'No recording available for ${programme} on ${channel}',
			'iptv.miniPlayerMissingRecordingNoProgramme' => ({required Object channel}) => 'No recording available for this programme on ${channel}',
			'iptv.miniPlayerLineBusy' => 'Line busy — another stream is using your connection',
			'iptv.miniPlayerWatchLive' => 'Watch live',
			'iptv.groupsOff' => ({required Object count}) => '${count} groups off',
			'iptv.refusalsTitle' => 'Connection refusals',
			'iptv.refusalsDescription' => 'Every time the provider refuses a request — what it answered and when. No usernames or passwords are stored here.',
			'iptv.refusalsEmpty' => 'No refusals recorded yet.',
			'iptv.refusalsCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '1 refusal recorded', other: '${n} refusals recorded', ), 
			'iptv.refusalsCopy' => 'Copy refusals',
			'iptv.refusalsCopied' => 'Refusals copied to clipboard',
			'iptv.refusalsClear' => 'Clear refusals',
			'iptv.refusalsCleared' => 'Refusals cleared',
			'iptv.refusalsTest' => 'Test the connection now',
			'iptv.refusalsTestOk' => 'Panel answered — the block has lifted',
			'iptv.refusalsTestRefused' => 'Still refused (HTTP 403) — see the newest entry',
			'iptv.refusalsTestFailed' => 'Test failed',
			'iptv.refusalsStatus' => 'Status',
			'iptv.refusalsTime' => 'Time',
			'iptv.refusalsConnection' => 'Connection',
			'iptv.refusalsNetwork' => 'Network',
			'iptv.refusalsUserAgent' => 'User-Agent',
			'iptv.refusalsHeaders' => 'Response headers',
			'iptv.refusalsBody' => 'Response body',
			'iptv.miniPlayerDecoder' => ({required Object decoder}) => 'Decoder: ${decoder}',
			'iptv.miniPlayerVo' => ({required Object vo}) => 'Video output: ${vo}',
			'iptv.miniPlayerRectOutcome' => ({required Object outcome}) => 'Rect wait: ${outcome}',
			'iptv.miniPlayerTimeToVideo' => ({required Object ms}) => 'First video packet: ${ms} ms',
			'iptv.miniPlayerMemoForced' => 'Memo forced software decode',
			'iptv.miniPlayerSurfaceReady' => ({required Object ready}) => 'Surface ready at open: ${ready}',
			'iptvCategories.title' => ({required Object name}) => '${name} categories',
			'iptvCategories.intro' => 'Turn off a category to hide its channels and on-demand titles. Changes apply right away.',
			'iptvCategories.hiddenTotal' => ({required Object count}) => '${count} categories hidden',
			'iptvCategories.liveTvHeading' => 'Live TV categories',
			'iptvCategories.moviesHeading' => 'Movies categories',
			'iptvCategories.seriesHeading' => 'TV Series categories',
			'iptvCategories.groupsHeading' => 'Groups',
			'iptvCategories.sectionCount' => ({required Object total, required Object hidden}) => '${total} categories, ${hidden} hidden',
			'iptvCategories.groupsSectionCount' => ({required Object total, required Object hidden}) => '${total} groups, ${hidden} hidden',
			'iptvCategories.initialsHeading' => 'Turn off whole groups at once',
			'iptvCategories.initialsSubheading' => 'These letters start a lot of category names — turning one off hides every category that starts with it, in Live TV, Movies and TV Series.',
			'iptvCategories.initialsSubheadingM3u' => 'These letters start a lot of group names — turning one off hides every group that starts with it.',
			'iptvCategories.initialRow' => ({required Object initial, required Object count}) => '${initial} — ${count} categories (all types)',
			'iptvCategories.initialRowM3u' => ({required Object initial, required Object count}) => '${initial} — ${count} groups',
			'iptvCategories.showAll' => 'Show all',
			'iptvCategories.hideAll' => 'Hide all',
			'iptvCategories.loadFailed' => 'Could not load the categories. Check the connection and try again.',
			'iptvCategories.sectionLoadFailed' => 'Could not load this section.',
			'iptvCategories.retry' => 'Retry',
			'iptvCategories.persistFailed' => 'Could not save that change. Try again.',
			'iptvCategories.unhiddenNeedsRefresh' => 'Those categories were cleared to save space. Refresh the catalog to bring their shows back.',
			'iptvCategories.unhiddenRefresh' => 'Refresh',
			'iptvCategories.unhiddenRefreshDone' => 'Catalog refreshed — the shows are back.',
			'iptvCategories.unhiddenRefreshFailed' => 'That refresh didn\'t finish. Try again.',
			_ => null,
		};
	}
}
