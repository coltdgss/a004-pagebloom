// © 2026 G-SS CO.,LTD
// Browser preview of Pagebloom (not shipped). Same screens as the app, with an
// in-memory SQLite database (no SQLCipher on the web), sample pages, and the
// Android-only parts (ads, purchases, notifications, widget, lock, voice,
// camera) left out. Every reload starts again from the sample pages.
import 'dart:async';
import 'dart:io' show Directory;
import 'dart:typed_data';

import 'package:drift/wasm.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/wasm.dart';

import '../features/spaces/space_scene.dart';
import '../features/spaces/space_unlocks.dart';
import '../features/templates/themes.dart';
import '../app/app.dart';
import '../app/bootstrap.dart';
import '../features/dictation/dictation.dart';
import '../app/home.dart';
import '../core/gss/adapters/noop_ports.dart';
import '../core/gss/analytics.dart';
import '../core/gss/consent.dart';
import '../core/gss/ports.dart';
import '../core/gss/privacy_service.dart';
import '../data/db/app_database.dart';
import '../data/media/media_store.dart';
import '../data/page_blocks.dart';
import '../data/repos/branch_repository.dart';
import '../data/repos/entry_repository.dart';
import '../data/repos/profile_repository.dart';
import '../data/repos/settings_repository.dart';
import '../features/insights/streak.dart';
import '../features/lock/lock_ports.dart';
import '../features/onboarding/entry_gate.dart';
import '../features/photos/photo_crop.dart';
import '../features/profile/photo_source.dart';
import '../features/profile/profile_gate.dart';
import '../features/profile/profile_service.dart';
import '../features/room/room_model.dart';
import '../features/styles/diary_style.dart';
import '../theme/appearance.dart';

/// No consent form on the web preview: treated as answered, no ads anyway.
class _PreviewConsent implements ConsentPort {
  static const _ok = ConsentSnapshot(
    known: true,
    canRequestAds: false,
    personalisedAllowed: false,
  );
  @override
  Future<ConsentSnapshot> current() async => _ok;
  @override
  Future<ConsentSnapshot> gatherConsent({
    required bool underAgeOfConsent,
  }) async => _ok;
  @override
  Future<ConsentSnapshot> showPrivacyOptions() async => _ok;
}

/// The ads SDK never starts in the preview.
class _NoAds implements AdsSdkPort {
  @override
  bool get initialised => false;
  @override
  Future<void> start(AdRequestSettings settings) async {}
  @override
  Future<void> update(AdRequestSettings settings) async {}
}

class _NoBiometrics implements BiometricPort {
  @override
  Future<bool> available() async => false;
  @override
  Future<bool> authenticate({
    required String reason,
    required String cancel,
  }) async => false;
}

/// CR-037 preview: photos picked from this computer or phone stay in memory
/// (the web has no app folder); a reload forgets them.
class _MemoryMedia extends MediaStore {
  _MemoryMedia() : super(Directory('/preview'), List.filled(32, 7));

  final _files = <String, Uint8List>{};
  var _n = 0;

  @override
  Future<String> put(List<int> bytes) async {
    final name = 'mem-${_n++}.bin';
    _files[name] = Uint8List.fromList(bytes);
    return name;
  }

  @override
  Future<Uint8List> read(String name) async =>
      _files[name] ?? (throw MediaCorruptException(name));

  @override
  Future<bool> exists(String name) async => _files.containsKey(name);

  @override
  Future<void> delete(Iterable<String> names) async {
    for (final n in names) {
      _files.remove(n);
    }
  }

  @override
  Future<void> deleteAll() async => _files.clear();
}

Future<void> main() async {
  // Android-only plugins answer "missing plugin" on the web; the preview
  // ignores those errors instead of stopping.
  await runZonedGuarded(_run, (_, _) {});
}

Future<void> _run() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ?fresh=1: a first launch, no sample pages, the real age and welcome
  // screens, default look (UX review of the first run).
  final fresh = Uri.base.queryParameters['fresh'] == '1';
  final sqlite = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
  sqlite.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
  final db = AppDatabase(WasmDatabase.inMemory(sqlite));
  final media = _MemoryMedia();
  final analytics = GssAnalytics(NoopAnalyticsPort());
  final settings = SettingsRepository(db);
  final privacy = PrivacyService(
    store: SettingsPrivacyStore(settings),
    ageSignal: NoAgeSignalPort(),
    consent: _PreviewConsent(),
    ads: _NoAds(),
    analytics: analytics,
  );
  final profiles = ProfileService(ProfileRepository(db), media);
  final s = AppServices.fromParts(
    db: db,
    media: media,
    analytics: analytics,
    privacy: privacy,
    profile: profiles,
    photoTool: true,
  );
  // CR-044 preview: a browser has no on-device recognizer, so Speak plays a
  // sample sentence to show how the words arrive. The phone app listens.
  s.dictation = _DemoDictation();
  await s.stickerWallet.load();
  await s.holdout.load();
  await s.removeAds.load();
  await s.framePacks.load();
  // CR-032 preview: every Space open so all eight can be tried, and the
  // preview starts in Blossom Garden so the motion shows at once.
  await settings.write(
    SpaceUnlocks.key,
    [
      for (final t in PagebloomTheme.values)
        if (!t.free) t.id,
    ].join(','),
  );
  if (!fresh) await settings.write(Appearance.key, PagebloomTheme.fairyland.id);
  await s.spacesPack.load();
  await s.spaces.load();
  await SpaceScene.load(settings);
  // CR-035 preview: starts in the Notebook diary style; Settings >
  // Appearance > Diary style switches between all four.
  if (!fresh) {
    await settings.write(DiaryStyleSetting.key, DiaryStyle.notebook.id);
  }
  await s.diaryStyle.load(settings);
  await s.writingDesk.load(settings);
  await MyRoom.load(settings); // CR-056
  await s.bulletMarker.load(settings);
  await s.language.load(settings); // CR-046
  await s.uiKit.load(settings); // CR-048
  await s.look.load(settings); // CR-052
  s.followDiaryLooks();

  // Onboarding done: adult, profile named, personal mode.
  final Profile profile;
  if (fresh) {
    profile = const Profile(displayName: '');
  } else {
    if (await privacy.start()) await privacy.setBirthYear(2001);
    profile = await profiles.completeWelcome(const Profile(displayName: 'Mai'));
    await _seed(db);
  }

  final photos = SystemPhotoPicker(); // the browser file picker
  final biometrics = _NoBiometrics();
  final appearance = await Appearance.load(settings); // CR-010 themes
  runApp(
    PagebloomApp(
      appearance: appearance,
      language: s.language,
      kit: s.uiKit,
      look: s.look,
      home: fresh
          ? EntryGate(
              privacy: privacy,
              analytics: analytics,
              child: ProfileGate(
                service: s.profile,
                photos: photos,
                cropper: showPhotoCrop,
                builder: (_, p) => PagebloomHome(
                  services: s,
                  appearance: appearance,
                  profile: p,
                  photos: photos,
                  version: '1.0.0 (preview)',
                  biometrics: biometrics,
                ),
              ),
            )
          : PagebloomHome(
              services: s,
              appearance: appearance,
              profile: profile,
              photos: photos,
              version: '1.0.0 (preview)',
              biometrics: biometrics,
            ),
    ),
  );
}

/// Sample pages over six weeks, two branches, a few frames and colours.
Future<void> _seed(AppDatabase db) async {
  final now = DateTime.now();
  final branches = BranchRepository(db);
  final work = await branches.create('Work', colour: 'sky');
  final launch = await branches.create(
    'Launch plan',
    colour: 'sage',
    parentId: work,
  );
  final trips = await branches.create('Trips', colour: 'blush');

  var n = 0;
  String id() => 'b${n++}';
  Future<String> page(
    int daysAgo,
    int hour,
    String mode,
    int mood,
    String text, {
    String? frame,
    String? layout,
    String? colour,
    List<String> tags = const [],
    List<PageBlock>? blocks,
    String? branch,
  }) async {
    final at = DateTime(now.year, now.month, now.day - daysAgo, hour, 12);
    final eid = await EntryWriter(db, clock: () => at).create(
      EntryDraft(
        mode: mode,
        mood: mood,
        localDate: localDateKey(at),
        body: text,
        frameId: frame,
        layoutId: layout,
        colour: colour,
        tags: tags,
        createdAt: at,
        blocksJson: blocks == null ? null : PageBlocks.encode(blocks),
      ),
    );
    if (branch != null) await branches.moveEntry(eid, branch);
    return eid;
  }

  await page(
    0,
    8,
    'personal',
    4,
    'Slow morning. Coffee on the balcony and the first sun in days.',
    frame: 'botanical',
    tags: ['morning'],
  );
  await page(
    1,
    18,
    'work',
    3,
    '',
    layout: 'meeting_note',
    branch: launch,
    blocks: [
      PageBlock(
        id: id(),
        kind: BlockKind.heading,
        text: 'Launch sync', // copy-ok: sample page content
      ),
      PageBlock(
        id: id(),
        kind: BlockKind.text,
        text: 'Store listing draft is ready. Screens need one more pass.', // copy-ok: sample page content
      ),
      PageBlock(
        id: id(),
        kind: BlockKind.checklist,
        items: const [
          CheckItem('Shoot 6 store screenshots', done: true),
          CheckItem('Write the short description'),
          CheckItem('Ask two friends to test'),
        ],
      ),
    ],
  );
  await page(
    2,
    21,
    'personal',
    5,
    'Dinner with Lan and Minh. We laughed until the waiter joined in.',
    frame: 'polaroid',
    tags: ['friends'],
  );
  await page(
    3,
    7,
    'personal',
    2,
    'Bad sleep. Short walk helped a little.',
    colour: 'lilac',
  );
  await page(
    4,
    17,
    'work',
    4,
    'Fixed the export bug. Small win, big relief.',
    layout: 'daily_log',
    branch: work,
  );
  await page(
    6,
    20,
    'personal',
    4,
    'Market day: peaches, flowers, a new mug.',
    frame: 'washi_tape',
    tags: ['weekend'],
  );
  await page(
    9,
    22,
    'personal',
    3,
    'Rainy evening, finished the book.',
    frame: 'night_journal',
    tags: ['books'],
  );
  await page(
    12,
    10,
    'personal',
    5,
    'Train to the coast. The sea was loud and bright.',
    frame: 'postcard',
    branch: trips,
    tags: ['travel'],
  );
  await page(
    13,
    19,
    'personal',
    4,
    'Seafood by the harbour, sunset from the pier.',
    frame: 'film_strip',
    branch: trips,
    tags: ['travel'],
  );
  await page(
    18,
    9,
    'work',
    2,
    'Long review day. Too many meetings.',
    layout: 'daily_log',
    branch: work,
  );
  await page(
    25,
    8,
    'personal',
    3,
    'New routine: ten minutes of stretching.',
    colour: 'sage',
  );
  await page(
    33,
    21,
    'personal',
    4,
    'Called Mum. She sends soup recipes now.',
    frame: 'scrapbook',
    tags: ['family'],
  );
  await page(
    40,
    12,
    'personal',
    5,
    'First page in Pagebloom. Hello!',
    frame: 'sunshine',
  );
}

/// Preview only: types a sample sentence word by word, as the phone's
/// recognizer would while someone speaks.
class _DemoDictation implements DictationPort {
  final _events = StreamController<DictationEvent>.broadcast();
  Timer? _timer;
  static const _words = [
    'today',
    'I',
    'walked',
    'by',
    'the',
    'lake',
    'and',
    'felt',
    'calm',
  ];

  @override
  Future<bool> available(String locale) async => true;

  @override
  Future<DictationStart> start(String locale) async {
    var i = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 320), (t) {
      i++;
      _events.add(DictationLevel(i.isEven ? .7 : .35));
      if (i <= _words.length) {
        _events.add(DictationPartial(_words.take(i).join(' ')));
      } else {
        t.cancel();
        _events.add(DictationFinal(_words.join(' ')));
        _events.add(const DictationLevel(0));
      }
    });
    return DictationStart.started;
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _events.add(const DictationEnd());
  }

  @override
  Future<void> cancel() async => _timer?.cancel();

  @override
  Stream<DictationEvent> get events => _events.stream;

  /// Preview: the first Speak shows the missing-pack offer (CR-045).
  bool _hasPack = false;

  @override
  Future<SpeechPack> pack(String locale) async => (
    state: _hasPack ? SpeechPackState.ready : SpeechPackState.missing,
    name: 'English',
  );

  @override
  Future<bool> download(String locale) async {
    var p = 0;
    Timer.periodic(const Duration(milliseconds: 250), (t) {
      p += 10;
      if (p < 100) {
        _events.add(DictationPack(PackDownload.progress, p));
      } else {
        t.cancel();
        _hasPack = true;
        _events.add(const DictationPack(PackDownload.done));
      }
    });
    return true;
  }
}
