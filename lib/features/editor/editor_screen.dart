// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../spaces/space_scene.dart';
import '../../core/gss/analytics.dart';
import '../../core/gss/stickers/sticker_shop.dart';
import '../../data/page_blocks.dart';
import '../ads/frame_packs.dart';
import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/calm_night.dart';
import '../../theme/brand.dart';
import '../../theme/motion.dart';
import '../../theme/glyphs.dart';
import '../insights/streak.dart';
import '../insights/feature_use.dart';
import '../insights/mood.dart';
import '../ink/page_pen_layer.dart';
import '../dictation/dictation.dart';
import '../dictation/speak_bar.dart';
import '../photos/free_photo.dart';
import '../photos/photo_grid.dart';
import '../photos/photo_service.dart';
import '../scan/scan_port.dart';
import '../stickers/sticker_picker.dart';
import '../stickers/sticker_tray.dart';
import '../styles/desk_paper.dart';
import '../styles/scrapbook_bits.dart';
import '../styles/diary_style.dart';
import '../templates/frames.dart';
import '../templates/template_catalog.dart';
import '../templates/template_picker.dart';
import '../voice/voice_panel.dart';
import '../voice/voice_service.dart';
import 'block_list.dart';
import 'list_markers.dart';
import 'pen_bar.dart';
import 'draft_store.dart';
import 'past_date_picker.dart';
import 'sticker_layer.dart';
import 'tags.dart';
import '../photos/photo_crop.dart';

/// A capture tool on the editor toolbar (ITEM-SCR06-08). Tools arrive with their
/// tasks (Voice T-012, Photo T-011, Scan T-013, Layout/Frames T-010); a tool
/// without a handler is not shown, so the toolbar never has a dead button.
class EditorTool {
  const EditorTool(this.label, this.glyph, this.onTap);
  final String Function(AppLocalizations) label;
  final GssGlyph glyph;
  final VoidCallback onTap;
}

/// SCR-06 Editor (FN-01): date, mood, text with #tags, Save. No ads (RULE-04).
class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.mode,
    required this.reader,
    required this.writer,
    required this.drafts,
    required this.analytics,
    this.entryId,
    this.initialDate,
    this.tools = const [],
    this.voice,
    this.dictation,
    this.photos,
    this.scanner,
    this.cropper,
    this.openVoice = false,
    this.onSaveError,
    this.stickers,
    this.framePacks,
    this.style,
    this.desk,
    this.bullet,
    this.onDefaultBullet,
    this.onRemoveAds,
    this.clock = DateTime.now,
    this.showTips = false,
    this.autosaveEvery = const Duration(seconds: 2),
  });

  /// CODE-MODE of a new page (from the Today switch).
  final String mode;
  final EntryReader reader;
  final EntryWriter writer;
  final DraftStore drafts;
  final GssAnalytics analytics;

  /// Edit an existing page (from Page view).
  final String? entryId;

  /// New page on a past day (from Calendar).
  final DateTime? initialDate;
  final List<EditorTool> tools;

  /// Voice notes (T-012); null hides the Voice tool.
  final VoiceService? voice;

  /// CR-044 Speak to write (on-device only); null, or not available on this
  /// phone, hides the Speak tool.
  final DictationPort? dictation;

  /// Photos in the page (T-011); null hides the Photo tool.
  final PhotoService? photos;

  /// Paper page scan (T-013); shown with [photos] only.
  final ScanPort? scanner;

  /// CR-047: crop a photo (one just picked, or from its sheet).
  final PhotoCropper? cropper;

  static const photosKey = ValueKey('editor.photos');
  static const photoRoomKey = ValueKey('editor.photoRoom');
  static const photoReplaceKey = ValueKey('editor.photo.replace');
  static const photoRemoveKey = ValueKey('editor.photo.remove');
  static const photoFreeKey = ValueKey('editor.photo.free');
  static const photoCropKey = ValueKey('editor.photo.crop');
  static const speakBarKey = ValueKey('editor.speak');

  /// FN-24 Voice note shortcut: open the recorder panel at start.
  final bool openVoice;

  /// A save failed (the rating prompt then skips the next success, AC FN22-02).
  final VoidCallback? onSaveError;

  /// Sticker picker and unlocks (T-032); null hides the Stickers tool.
  final StickerShop? stickers;

  /// Extra frame packs and their rewarded unlock (T-024, AD-04); null hides
  /// the pack frames.
  final FramePacks? framePacks;

  /// CR-035: diary style and writing desk give a plain personal page its
  /// paper (ruled, vellum, dot grid, typewriter, rain, lamp). Null = plain.
  final ValueListenable<DiaryStyle>? style;
  final ValueListenable<WritingDesk>? desk;

  /// CR-036: the default bullet icon, and where a new default is saved.
  final ValueListenable<ListMarker>? bullet;
  final ValueChanged<ListMarker>? onDefaultBullet;

  /// Opens Remove ads (T-025) from an unlock offer.
  final VoidCallback? onRemoveAds;

  static const stickerLayerKey = ValueKey('editor.stickers');
  static const pageScrollKey = ValueKey('editor.page');
  static const pageBackgroundKey = ValueKey('editor.pageBackground');
  final DateTime Function() clock;

  /// CR-028 ITEM-SCR06-24: first-use tool tips (on in the app).
  final bool showTips;
  final Duration autosaveEvery;

  static const maxChars = 10000;
  static const counterFrom = 9500;

  /// CR-054: the Notebook's resting pen opens the Pen tool.
  static const nibKey = ValueKey('editor.nib');
  static const closeKey = ValueKey('editor.close');
  static const saveKey = ValueKey('editor.save');
  static const unsavedKey = ValueKey('editor.unsaved');
  static const dateKey = ValueKey('editor.date');
  static const textKey = ValueKey('editor.text');
  static const moodRowKey = ValueKey('editor.moods');
  static const counterKey = ValueKey('editor.counter');
  static ValueKey<String> moodKey(int level) => ValueKey('editor.mood.$level');

  /// CR-028 keys.
  static const anotherPromptKey = ValueKey('editor.anotherPrompt');
  static const reasonsKey = ValueKey('editor.reasons');
  static ValueKey<String> reasonKey(int i) => ValueKey('editor.reason.$i');
  static const tipKey = ValueKey('editor.tip');

  /// CR-029 keys.
  static const savedKey = ValueKey('editor.saved');
  static const titleKey = ValueKey('editor.title');
  static const stampKey = ValueKey('editor.stamp');
  static const topToggleKey = ValueKey('editor.topToggle');
  static const bottomToggleKey = ValueKey('editor.bottomToggle');

  /// TBL-07 key: tools whose first-use tip was shown (CR-028).
  static const hintsKey = 'hints.seen';
  static const photosExplainedKey = 'photos.explained';
  static const photosExplainKey = ValueKey('editor.photosExplain');
  static const photosExplainGoKey = ValueKey('editor.photosExplain.go');

  /// CR-028 ITEM-SCR06-23: reason chips write ordinary #tags.
  static final List<String Function(AppLocalizations)> reasons = [
    (l) => l.reasonWork,
    (l) => l.reasonStudy,
    (l) => l.reasonFamily,
    (l) => l.reasonFriends,
    (l) => l.reasonHealth,
    (l) => l.reasonSleep,
    (l) => l.reasonWeather,
  ];

  /// CR-023: the small chip that stands for the picked mood.
  static const moodChipKey = ValueKey('editor.moodChip');
  static const focusKey = ValueKey('editor.focus');
  static const toolbarKey = ValueKey('editor.toolbar');
  static const penBarKey = ValueKey('editor.penBar');
  static const rulesKey = ValueKey('editor.rules');

  /// CR-023: the longest line of text on a wide screen, in dp.
  static const maxLine = 680.0;
  static ValueKey<String> tagKey(String tag) => ValueKey('editor.tag.$tag');

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen>
    with SingleTickerProviderStateMixin {
  final _text = TextEditingController();
  final _textFocus = FocusNode();
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: Motion.shake,
  );
  late String _mode = widget.mode;
  late DateTime _createdAt = _initialTime();
  late DateTime _openedAt = _createdAt;

  /// CR-029 ITEM-SCR06-25 page title.
  final _title = TextEditingController();

  /// CR-029 ITEM-SCR06-26: the exact ticked moment (ms since epoch) or null.
  int? _stampedMs;
  int? _mood;
  bool _loaded = false;
  bool _saving = false;

  /// CR-030: the save worked; a tick is drawn before the editor closes.
  bool _saved = false;
  bool _dirty = false;
  bool _tagWarned = false;

  // CR-023 focus editor: the five moods fold into one chip once picked; the
  // mood row and tools step aside while the page scrolls down or the user
  // types, and focus mode keeps them away until the user asks.
  bool _moodOpen = false;
  // CR-029: the top bar and the bottom toolbar fold and open on their own.
  bool _top = true;
  bool _bottom = true;

  /// CR-038 sticker tray under the page.
  bool _trayOpen = false;
  bool _trayDragging = false;
  bool _trayHot = false;
  final _trayKey = GlobalKey();
  final _stickerAreaKey = GlobalKey();
  bool _focus = false;

  /// CR-028: which writing prompt of the time-of-day set shows (ITEM-SCR06-22).
  int _promptIndex = 0;

  // CR-023 phase B: the page pen layer and its tools. Undo and Redo keep the
  // changes made since the editor opened.
  List<InkStroke> _pen = const [];
  bool _penMode = false;
  PenTool _penTool = PenTool.pen;
  bool _eraseArea = false;
  InkPen _inkColour = InkPen.ink;

  /// CR-050: the highlighter keeps its own colour.
  InkPen _markerColour = InkPen.yellow;

  InkPen get _penColour =>
      _penTool == PenTool.highlighter ? _markerColour : _inkColour;
  InkWidth _penWidth = InkWidth.medium;
  Set<int> _penSel = const {};
  final List<List<InkStroke>> _penPast = [];
  final List<List<InkStroke>> _penFuture = [];
  static const _penHistory = 50;

  /// Pen-mode zoom (1..3) and the shift of the zoomed page, in dp.
  double _zoom = 1;
  Offset _pan = Offset.zero;
  final _pageKey = GlobalKey();

  void _setPen(List<InkStroke> next) => setState(() {
    _penPast.add(_pen);
    if (_penPast.length > _penHistory) _penPast.removeAt(0);
    _penFuture.clear();
    // A move or resize keeps the lasso selection (same lines, same order).
    if (next.length != _pen.length) _penSel = const {};
    _pen = next;
    _dirty = true;
  });

  void _penUndo() => setState(() {
    if (_penPast.isEmpty) return;
    _penFuture.add(_pen);
    _pen = _penPast.removeLast();
    _penSel = const {};
    _dirty = true;
  });

  void _penRedo() => setState(() {
    if (_penFuture.isEmpty) return;
    _penPast.add(_pen);
    _pen = _penFuture.removeLast();
    _penSel = const {};
    _dirty = true;
  });

  void _enterPen() {
    FocusScope.of(context).unfocus();
    setState(() {
      _penMode = true;
      _top = _bottom = true;
    });
  }

  void _leavePen() => setState(() {
    _penMode = false;
    _penSel = const {};
    _zoom = 1;
    _pan = Offset.zero;
  });

  void _pickPenTool(PenTool t) => setState(() {
    if (t == PenTool.eraseStroke || t == PenTool.eraseArea) {
      final onEraser =
          _penTool == PenTool.eraseStroke || _penTool == PenTool.eraseArea;
      // A second tap on Eraser switches whole lines / part of a line.
      if (onEraser) _eraseArea = !_eraseArea;
      _penTool = _eraseArea ? PenTool.eraseArea : PenTool.eraseStroke;
    } else {
      _penTool = t;
    }
    if (_penTool != PenTool.lasso) _penSel = const {};
  });

  void _deleteSelection() {
    final sel = _penSel;
    _setPen([
      for (var i = 0; i < _pen.length; i++)
        if (!sel.contains(i)) _pen[i],
    ]);
  }

  /// Two fingers in pen mode: pinch zooms around the fingers (1x..3x),
  /// moving pans the zoomed page and scrolls past its edges.
  void _onTwoFinger(Offset move, double scale, Offset focal) {
    final w = _view.width;
    final h = (_pageKey.currentContext?.size?.height ?? _view.height);
    final z = _zoom;
    final z2 = (z * scale).clamp(1.0, 3.0);
    var px = _pan.dx + focal.dx * (z2 - z) - move.dx * z;
    var py = _pan.dy + focal.dy * (z2 - z) - move.dy * z;
    px = px.clamp(0.0, w * (z2 - 1));
    final maxY = h * (z2 - 1);
    var extra = 0.0;
    if (py < 0) {
      extra = py;
      py = 0;
    } else if (py > maxY) {
      extra = py - maxY;
      py = maxY;
    }
    setState(() {
      _zoom = z2;
      _pan = Offset(px, py);
    });
    if (extra != 0 && _scroll.hasClients) {
      _scroll.jumpTo(
        (_scroll.offset + extra).clamp(0.0, _scroll.position.maxScrollExtent),
      );
    }
  }

  ParsedTags _tags = const ParsedTags([]);
  Timer? _autosave;
  final List<VoiceClip> _clips = [];
  final Set<String> _removedMedia = {};

  // T-011: pictures by media_item id, and the ones not saved yet.
  final Map<String, Uint8List> _photoBytes = {};
  final Map<String, DraftPhoto> _pendingPhotos = {};
  final Set<String> _scanIds = {}; // media ids of scanned paper pages
  late bool _voiceOpen = widget.openVoice && widget.voice != null;

  /// CR-044: on-device speech works here, and the speak bar is open.
  bool _speakOk = false;
  bool _speakOpen = false;

  /// The language people speak is the phone's, not the app's (English).
  String get _speakLocale =>
      WidgetsBinding.instance.platformDispatcher.locale.toLanguageTag();
  String? _playing;

  // CR-016 blocks. The lead text block is edited through [_text]; media blocks
  // keep their saved place and are written back around the editable blocks.
  String _leadId = 'lead';
  List<PageBlock> _blocks = const [PageBlock(id: 'lead', kind: BlockKind.text)];
  List<(int, PageBlock)> _mediaBlocks = const [];
  int _seq = 0;

  /// T-010 page look (SCR-07): Work layout, Personal frame family and colour.
  PageLook _look = const PageLook();

  Future<void> _openTemplates() => showTemplatePicker(
    context,
    mode: _mode,
    current: _look,
    onApply: _applyLook,
    packs: widget.framePacks,
    onRemoveAds: widget.onRemoveAds,
    onUnlocked: (_) => unawaited(
      logFeatureUseOncePerDay(
        widget.drafts.settings,
        widget.analytics,
        'A004-FN-13',
        localDateKey(widget.clock()),
      ),
    ),
  );

  /// EVT-SCR07-01: applies at once. A new Work layout rebuilds the sections and
  /// keeps every piece of content (AC FN05-02).
  void _applyLook(PageLook next) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    setState(() {
      final to = layoutById(next.layoutId);
      if (to != null && next.layoutId != _look.layoutId) {
        _blocks = switchLayout(
          l: l10n,
          blocks: [
            for (final b in _blocks)
              b.id == _leadId ? b.copyWith(text: _text.text) : b,
          ],
          leadId: _leadId,
          to: to,
          newId: _newBlockId,
          locale: locale,
        );
      }
      _look = next;
      _dirty = true;
    });
  }

  /// CR-016 sticker layer; placements use fractions of the page area.
  List<StickerPlacement> _stickers = const [];

  /// CR-022: the page scrolls with its stickers; new ones land in view.
  final _scroll = ScrollController();
  final _contentKey = GlobalKey();
  Size _view = Size.zero;

  /// Page height the stickers need (their lowest edge plus a margin).
  double _stickerRoom(double w) {
    var low = 0.0;
    for (final s in _stickers) {
      final bottom = s.y * w + 48 * s.scale + 16;
      if (bottom > low) low = bottom;
    }
    // CR-023: the page also reaches past the lowest pen line.
    for (final s in _pen) {
      for (final p in s.points) {
        final bottom = p.y * w + 24;
        if (bottom > low) low = bottom;
      }
    }
    return low;
  }

  String? get _stickerJson =>
      _stickers.isEmpty ? null : StickerPlacement.encode(_stickers);

  /// CR-038: the Stickers tool opens the tray under the page; its All
  /// button opens the full sheet.
  void _openTray() => setState(() {
    _trayOpen = true;
    _voiceOpen = false;
  });

  Future<void> _addSticker() async {
    final shop = widget.stickers;
    if (shop == null) return;
    final id = await showStickerPicker(context, shop);
    if (!mounted || id == null) return;
    _placeSticker(id);
  }

  /// CR-038: a sticker dragged from the tray lands where it was let go.
  void _dropSticker(String id, Offset global) {
    final box =
        _stickerAreaKey.currentContext?.findRenderObject() as RenderBox?;
    final w = box?.size.width ?? 0;
    if (box == null || w <= 0) return _placeSticker(id);
    final at = box.globalToLocal(global);
    setState(() {
      _stickers = [
        ..._stickers,
        StickerPlacement(
          id: 's${_newBlockId()}',
          stickerId: id,
          x: at.dx / w,
          y: at.dy / w,
        ),
      ];
      _dirty = true;
    });
  }

  /// CR-038: is [global] over the open tray?
  bool _overTray(Offset global) {
    if (!_trayOpen) return false;
    final box = _trayKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    return (box.localToGlobal(Offset.zero) & box.size).contains(global);
  }

  void _placeSticker(String id) {
    // New stickers land just below the words, toward the right, a little
    // apart from the last one: never over the text or the mood and date
    // (Android check 13/12). The page grows to fit and scrolls to show it.
    final n = _stickers.length % 5;
    final w = _view.width;
    final box = _contentKey.currentContext?.findRenderObject() as RenderBox?;
    final textBottom = box?.size.height ?? _view.height * .4;
    final y = w <= 0 ? 0.6 : (textBottom + 56) / w + 0.06 * n;
    setState(() {
      _stickers = [
        ..._stickers,
        StickerPlacement(
          id: 's${_newBlockId()}',
          stickerId: id,
          x: 0.72 - 0.1 * n,
          y: y,
        ),
      ];
      _dirty = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || w <= 0) return;
      final target = (y * w - _view.height * .6).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      );
      if (target > _scroll.offset) {
        if (Motion.reduced(context)) {
          _scroll.jumpTo(target);
        } else {
          _scroll.animateTo(
            target,
            duration: Motion.follow,
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  void _onStickers(List<StickerPlacement> next) {
    final before = freePhotoIds(_stickers.map((s) => s.stickerId));
    final after = freePhotoIds(next.map((s) => s.stickerId));
    setState(() {
      _stickers = next;
      _dirty = true;
    });
    // CR-043: Remove on a free photo's frame puts it back in the collage.
    if (after.length < before.length) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).photoBackToGrid)),
        );
    }
  }

  String _newBlockId() =>
      'b${widget.clock().microsecondsSinceEpoch.toRadixString(36)}${_seq++}';

  /// Splits a stored block list into editable blocks and media anchors, and
  /// picks the first text block as the lead (one is added if none exists).
  void _applyBlocks(List<PageBlock> all) {
    final editable = <PageBlock>[];
    final media = <(int, PageBlock)>[];
    for (var i = 0; i < all.length; i++) {
      if (all[i].isMedia) {
        media.add((i, all[i]));
      } else {
        editable.add(all[i]);
      }
    }
    var lead = editable.where((b) => b.kind == BlockKind.text).firstOrNull;
    if (lead == null) {
      lead = PageBlock(id: _newBlockId(), kind: BlockKind.text);
      editable.insert(0, lead);
    }
    _leadId = lead.id;
    _blocks = editable;
    _mediaBlocks = media;
    _text.text = lead.text;
  }

  /// The full block list as it will be saved.
  List<PageBlock> _allBlocks() {
    final out = [
      for (final b in _blocks)
        b.id == _leadId ? b.copyWith(text: _text.text) : b,
    ];
    for (final (i, b) in _mediaBlocks) {
      if (_removedMedia.contains(b.mediaId)) continue;
      out.insert(i.clamp(0, out.length), b);
    }
    return out;
  }

  String _blocksJson() => PageBlocks.encode(_allBlocks(), pen: _pen);

  Future<void> _addBlock() async {
    final kind = await pickBlockKind(context);
    if (kind == null || !mounted) return;
    setState(() {
      _blocks = [
        ..._blocks,
        PageBlock(
          id: _newBlockId(),
          kind: kind,
          items:
              kind == BlockKind.checklist ||
                  kind == BlockKind.bullets ||
                  kind == BlockKind.numbers
              ? const [CheckItem('')]
              : const [],
          marker: kind == BlockKind.bullets
              ? (widget.bullet?.value ?? ListMarker.dot).name
              : null,
        ),
      ];
      _dirty = true;
    });
  }

  // The lead block's text lives in [_text]; its copy in [_blocks] is refreshed
  // only when saving (_allBlocks), so never read it back here.
  void _onBlocks(List<PageBlock> next) => setState(() {
    _blocks = next;
    _dirty = true;
  });

  DateTime _initialTime() {
    final now = widget.clock();
    final d = widget.initialDate;
    return d == null
        ? now
        : DateTime(d.year, d.month, d.day, now.hour, now.minute);
  }

  @override
  void initState() {
    super.initState();
    _lastText = _text.text;
    _text.addListener(_onText);
    widget.dictation?.available(_speakLocale).then((ok) {
      if (mounted && ok) setState(() => _speakOk = true);
    });
    _title.addListener(() {
      if (_title.text == _lastTitle) return;
      _lastTitle = _title.text;
      if (_loaded) setState(() => _dirty = true);
    });
    _load();
  }

  @override
  void dispose() {
    _autosave?.cancel();
    widget.voice?.stopPlaying();
    _text.dispose();
    _textFocus.dispose();
    _title.dispose();
    _scroll.dispose();
    _shake.dispose();
    if (_focus) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.entryId != null) {
      final e = await widget.reader.byId(widget.entryId!);
      if (e != null) {
        _mode = e.mode;
        _mood = e.mood;
        _createdAt = e.createdAt.toLocal();
        _title.text = e.title ?? '';
        _stampedMs = e.stampedAtMs;
        if (_stampedMs != null) {
          _createdAt = DateTime.fromMillisecondsSinceEpoch(_stampedMs!);
        }
        _stickers = StickerPlacement.decode(e.stickerJson);
        _look = PageLook(
          layoutId: e.layoutId,
          frameId: e.frameId,
          colour: e.colour,
        );
        final media = await widget.reader.media(widget.entryId!);
        _pen = PageBlocks.decodePen(e.blocksJson);
        _applyBlocks(
          PageBlocks.load(
            blocksJson: e.blocksJson,
            body: e.body,
            media: [for (final m in media) (id: m.id, kind: m.kind)],
          ),
        );
      }
      _clips.addAll(await _savedClips());
      await _readSavedPhotos();
    }
    final draft = await widget.drafts.read();
    if (draft != null && draft.entryId == widget.entryId) {
      _mode = draft.mode;
      _mood = draft.mood;
      _createdAt = draft.createdAt;
      _title.text = draft.title ?? '';
      _stampedMs = draft.stampedAtMs;
      if (draft.stickerJson != null) {
        _stickers = StickerPlacement.decode(draft.stickerJson);
      }
      _look = PageLook(
        layoutId: draft.layoutId,
        frameId: draft.frameId,
        colour: draft.colour,
      );
      if (draft.blocksJson != null) {
        final media = _mediaBlocks;
        _applyBlocks(PageBlocks.decode(draft.blocksJson!));
        _pen = PageBlocks.decodePen(draft.blocksJson);
        if (_mediaBlocks.isEmpty) _mediaBlocks = media;
      } else {
        _text.text = draft.body;
      }
      _removedMedia.addAll(draft.removedMedia);
      for (final p in draft.photos) {
        _pendingPhotos[p.id] = p;
        if (p.kind == 'scan') _scanIds.add(p.id);
        final bytes = await widget.photos?.read(p.fileName);
        if (bytes != null) _photoBytes[p.id] = bytes;
      }
      _clips
        ..removeWhere((c) => _removedMedia.contains(c.mediaId))
        ..addAll([
          for (final c in draft.voice)
            VoiceClip(
              fileName: c.fileName,
              durationMs: c.durationMs,
              bytes: c.bytes,
            ),
        ]);
      _dirty = true;
      if (mounted) _showDraftRestored();
    }
    if (!mounted) return;
    _openedAt = _stampedMs == null ? _createdAt : _openedAt;
    _lastTitle = _title.text;
    setState(() => _loaded = true);
    // CR-028: a new, empty page opens ready to type (not with a screen reader,
    // which should start at the top of the screen).
    if (widget.entryId == null &&
        _text.text.isEmpty &&
        _blocks.length <= 1 &&
        !MediaQuery.of(context).accessibleNavigation) {
      // After this frame: the field is enabled only once loaded.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _text.text.isEmpty) _textFocus.requestFocus();
      });
    }
    _autosave = Timer.periodic(widget.autosaveEvery, (_) => _saveDraft());
  }

  Future<List<VoiceClip>> _savedClips() async {
    if (widget.entryId == null) return const [];
    return [
      for (final m in await widget.reader.media(widget.entryId!))
        if (m.kind == 'voice')
          VoiceClip(
            fileName: m.fileName,
            durationMs: m.durationMs ?? 0,
            bytes: m.bytes,
            mediaId: m.id,
          ),
    ];
  }

  Future<void> _readSavedPhotos() async {
    final photos = widget.photos;
    if (photos == null || widget.entryId == null) return;
    for (final m in await widget.reader.media(widget.entryId!)) {
      if (m.kind == 'voice') continue;
      if (m.kind == 'scan') _scanIds.add(m.id);
      final bytes = await photos.read(m.fileName);
      if (bytes != null) _photoBytes[m.id] = bytes;
    }
  }

  /// Photo blocks on the page now, in page order.
  List<PageBlock> get _photoBlocks => [
    for (final b in _allBlocks())
      if (b.kind == BlockKind.photo) b,
  ];

  /// CR-043: photos still in the collage (not placed freely).
  List<PageBlock> get _gridPhotos {
    final free = freePhotoIds(_stickers.map((s) => s.stickerId));
    return [
      for (final b in _photoBlocks)
        if (!free.contains(b.mediaId)) b,
    ];
  }

  /// CR-043: takes a photo out of the collage onto the page, where it moves,
  /// turns and scales like a sticker.
  void _freePhoto(PageBlock block) {
    // It lands in the middle of what is on screen now.
    final w = _view.width;
    final top = _scroll.hasClients ? _scroll.offset : 0.0;
    final y = w <= 0 ? 0.6 : (top + _view.height * .42) / w;
    setState(() {
      _stickers = [
        ..._stickers,
        StickerPlacement(
          id: 's${_newBlockId()}',
          stickerId: '$freePhotoPrefix${block.mediaId}',
          x: 0.5,
          y: y,
          scale: 1.8,
          rotation: -0.05,
        ),
      ];
      _dirty = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).photoFreeHint)),
    );
  }

  /// Drops the free placement of photo [mediaId], if any.
  void _unfreePhoto(String mediaId) => _stickers = [
    for (final s in _stickers)
      if (s.stickerId != '$freePhotoPrefix$mediaId') s,
  ];

  /// EVT-SCR06-04 Photo: fills the free slots, at most six (MSG-E-03).
  Future<void> _addPhotos() async {
    final photos = widget.photos;
    if (photos == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    final room = PhotoService.maxPerPage - _photoBlocks.length;
    if (room <= 0) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgE03)));
      return;
    }
    if (!await _photosExplained() || !mounted) return;
    final pick = await photos.pick(room);
    if (!mounted) {
      await photos.discard([for (final p in pick.photos) p.fileName]);
      return;
    }
    if (pick.photos.isNotEmpty) {
      setState(() {
        for (final p in pick.photos) {
          _appendPhoto(p);
        }
        _dirty = true;
      });
      _saveDraft();
      // CR-047: one new photo opens the crop at once; with several, each
      // photo's sheet has Crop photo.
      if (pick.photos.length == 1) await _cropPhoto(pick.photos.single.id);
      logFeatureUseOncePerDay(
        widget.drafts.settings,
        widget.analytics,
        'A004-FN-04',
        localDateKey(widget.clock()),
      );
    }
    if (pick.failed > 0) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgE13)));
    } else if (pick.overLimit) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgE03)));
    }
  }

  /// CR-037 (ITEM-SCR06-34): before the first photo pick, one short card says
  /// what happens. The system picker hands over only the photos the person
  /// taps, so the app asks for no photo library permission (Android Photo
  /// Picker, iOS PHPicker). Shown once (TBL-07 photos.explained), with the
  /// first-use tips.
  Future<bool> _photosExplained() async {
    if (!widget.showTips) return true;
    final settings = widget.drafts.settings;
    if (await settings.read(EditorScreen.photosExplainedKey) != null) {
      return true;
    }
    if (!mounted) return false;
    final l10n = AppLocalizations.of(context);
    final go = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            key: EditorScreen.photosExplainKey,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GlyphIcon(GssGlyph.photo, size: 32),
              const SizedBox(height: 12),
              Text(
                l10n.photoExplainTitle,
                style: Theme.of(c).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final line in [
                l10n.photoExplainPick,
                l10n.photoExplainLock,
                l10n.photoExplainLimit,
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 3, right: 10),
                        child: MarkerIcon(ListMarker.check, size: 16),
                      ),
                      Expanded(child: Text(line)),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: EditorScreen.photosExplainGoKey,
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(l10n.photoExplainGo),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(l10n.photoExplainLater),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (go != true) return false;
    await settings.write(EditorScreen.photosExplainedKey, '1');
    return true;
  }

  void _keepPhoto(NewPagePhoto p, {String kind = 'photo'}) {
    _photoBytes[p.id] = p.bytes;
    _pendingPhotos[p.id] = DraftPhoto(
      p.id,
      p.fileName,
      p.bytes.length,
      kind: kind,
    );
    if (kind == 'scan') _scanIds.add(p.id);
  }

  /// A new photo or scan goes after the last block.
  void _appendPhoto(NewPagePhoto p, {String kind = 'photo'}) {
    _keepPhoto(p, kind: kind);
    _mediaBlocks = [
      ..._mediaBlocks,
      (
        _allBlocks().length,
        PageBlock(id: _newBlockId(), kind: BlockKind.photo, mediaId: p.id),
      ),
    ];
  }

  /// EVT-SCR06-05 Scan: the system scanner crops and flattens a paper page;
  /// it counts as one of the six photos. No scanner: MSG-E-04, then Photo.
  Future<void> _scan() async {
    final scanner = widget.scanner;
    final photos = widget.photos;
    if (scanner == null || photos == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    if (_photoBlocks.length >= PhotoService.maxPerPage) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgE03)));
      return;
    }
    final outcome = await scanner.scan();
    if (!mounted) return;
    switch (outcome) {
      case ScanCancelled():
        return;
      case ScanUnavailable():
        messenger.showSnackBar(SnackBar(content: Text(l10n.msgE04)));
        await _addPhotos();
      case Scanned(:final image):
        final p = await photos.store(image);
        if (!mounted) {
          if (p != null) await photos.discard([p.fileName]);
          return;
        }
        if (p == null) {
          messenger.showSnackBar(SnackBar(content: Text(l10n.msgE13)));
          return;
        }
        setState(() {
          _appendPhoto(p, kind: 'scan');
          _dirty = true;
        });
        _saveDraft();
        logFeatureUseOncePerDay(
          widget.drafts.settings,
          widget.analytics,
          'A004-FN-03',
          localDateKey(widget.clock()),
        );
    }
  }

  /// Drops media [id] from the page: a saved photo is removed on Save, a new
  /// one has its file deleted now.
  void _dropPhoto(String id) {
    final pending = _pendingPhotos.remove(id);
    if (pending != null) {
      widget.photos?.discard([pending.fileName]);
    } else {
      _removedMedia.add(id);
    }
    _photoBytes.remove(id);
    _scanIds.remove(id);
  }

  /// CR-047 ITEM-SCR06-41: keep only part of photo [mediaId]. The cut is
  /// stored as a new photo in its place; cancelling changes nothing.
  Future<void> _cropPhoto(String mediaId) async {
    final crop = widget.cropper;
    final photos = widget.photos;
    final bytes = _photoBytes[mediaId];
    if (crop == null || photos == null || bytes == null || !mounted) return;
    final cut = await crop(context, bytes, CropKind.page);
    if (cut == null || !mounted) return;
    final p = await photos.store(cut);
    if (!mounted) {
      if (p != null) await photos.discard([p.fileName]);
      return;
    }
    if (p == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).msgE13)),
      );
      return;
    }
    final wasScan = _scanIds.contains(mediaId);
    setState(() {
      _dropPhoto(mediaId);
      _keepPhoto(p, kind: wasScan ? 'scan' : 'photo');
      _mediaBlocks = [
        for (final (i, m) in _mediaBlocks)
          m.mediaId == mediaId ? (i, m.copyWith(mediaId: p.id)) : (i, m),
      ];
      _dirty = true;
    });
    _saveDraft();
  }

  /// ITEM-SCR06-09 tap or long press: replace or remove that photo.
  Future<void> _editPhoto(int index) async {
    final blocks = _gridPhotos;
    if (index >= blocks.length) return;
    final block = blocks[index];
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: EditorScreen.photoReplaceKey,
              leading: const GlyphIcon(GssGlyph.photo),
              title: Text(l10n.photoReplace),
              onTap: () => Navigator.pop(c, 'replace'),
            ),
            if (widget.cropper != null && _photoBytes[block.mediaId] != null)
              ListTile(
                key: EditorScreen.photoCropKey,
                leading: const GlyphIcon(GssGlyph.crop),
                title: Text(l10n.photoCrop),
                onTap: () => Navigator.pop(c, 'crop'),
              ),
            ListTile(
              key: EditorScreen.photoFreeKey,
              leading: const GlyphIcon(GssGlyph.sticker),
              title: Text(l10n.photoFree),
              onTap: () => Navigator.pop(c, 'free'),
            ),
            ListTile(
              key: EditorScreen.photoRemoveKey,
              leading: const GlyphIcon(GssGlyph.trash),
              title: Text(l10n.photoRemove),
              onTap: () => Navigator.pop(c, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'free') return _freePhoto(block);
    if (choice == 'crop') return _cropPhoto(block.mediaId!);
    if (choice == 'remove') {
      setState(() {
        _unfreePhoto(block.mediaId!);
        _dropPhoto(block.mediaId!);
        _mediaBlocks = [
          for (final m in _mediaBlocks)
            if (m.$2.id != block.id) m,
        ];
        _dirty = true;
      });
      _saveDraft();
      return;
    }
    final photos = widget.photos;
    if (photos == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final pick = await photos.pick(1);
    if (!mounted) {
      await photos.discard([for (final p in pick.photos) p.fileName]);
      return;
    }
    if (pick.photos.isEmpty) {
      if (pick.failed > 0) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.msgE13)));
      }
      return;
    }
    final p = pick.photos.first;
    setState(() {
      _dropPhoto(block.mediaId!);
      _keepPhoto(p);
      _mediaBlocks = [
        for (final (i, m) in _mediaBlocks)
          m.id == block.id ? (i, m.copyWith(mediaId: p.id)) : (i, m),
      ];
      _dirty = true;
    });
    _saveDraft();
  }

  /// ITEM-SCR06-09: the photo collage, then how many more fit and Add photo.
  List<Widget> _photoSection(AppLocalizations l10n, ThemeData theme) {
    if (widget.photos == null) return const [];
    final all = _photoBlocks;
    if (all.isEmpty) return const [];
    final room = PhotoService.maxPerPage - all.length;
    // CR-043: photos placed freely on the page leave the collage.
    final blocks = _gridPhotos;
    return [
      if (blocks.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: PhotoGrid(
            key: EditorScreen.photosKey,
            photos: [for (final b in blocks) _photoBytes[b.mediaId]],
            captions: [
              for (final b in blocks)
                _scanIds.contains(b.mediaId)
                    ? l10n.scanTag(
                        MaterialLocalizations.of(context)
                            .formatShortMonthDay(_createdAt),
                      )
                    : null,
            ],
            onTap: _loaded ? _editPhoto : null,
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.photoRoom(room),
                key: EditorScreen.photoRoomKey,
                style: theme.textTheme.bodySmall,
              ),
            ),
            if (room > 0)
              TextButton.icon(
                onPressed: _loaded ? _addPhotos : null,
                icon: const GlyphIcon(GssGlyph.add, size: 18),
                label: Text(l10n.editorAddPhoto),
              ),
          ],
        ),
      ),
    ];
  }

  Iterable<VoiceClip> get _pendingClips =>
      _clips.where((c) => c.mediaId == null);

  /// Clips that never reached a saved page are deleted with the draft.
  Future<void> _discardPending() async {
    await widget.voice?.stopPlaying();
    await widget.voice?.discard(_pendingClips.toList());
    _clips.removeWhere((c) => c.mediaId == null);
    await widget.photos?.discard([
      for (final p in _pendingPhotos.values) p.fileName,
    ]);
    for (final id in _pendingPhotos.keys) {
      _photoBytes.remove(id);
    }
    _pendingPhotos.clear();
  }

  /// CR-044: the speak bar replaces the keyboard and other panels.
  void _openSpeak() {
    FocusScope.of(context).unfocus();
    setState(() {
      _speakOpen = true;
      _voiceOpen = false;
      _trayOpen = false;
    });
  }

  /// A finished spoken phrase goes in at the caret (or at the end).
  void _speakPhrase(String phrase) {
    final v = _text.value;
    final at = v.selection.isValid ? v.selection.extentOffset : v.text.length;
    final r = insertDictated(v.text, at, phrase);
    var text = r.text;
    var caret = r.caret;
    if (text.length > EditorScreen.maxChars) {
      text = text.substring(0, EditorScreen.maxChars);
      caret = caret.clamp(0, text.length);
    }
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: caret),
    );
  }

  void _openVoice() {
    FocusScope.of(context).unfocus(); // the panel replaces the keyboard
    setState(() => _voiceOpen = true);
  }

  void _addClip(VoiceClip clip) {
    if (!mounted) {
      widget.voice?.discard([clip]);
      return;
    }
    setState(() {
      _clips.add(clip);
      _dirty = true;
    });
    _saveDraft();
    logFeatureUseOncePerDay(
      widget.drafts.settings,
      widget.analytics,
      'A004-FN-02',
      localDateKey(widget.clock()),
    );
  }

  Future<void> _playClip(VoiceClip clip) async {
    final voice = widget.voice;
    if (voice == null) return;
    if (_playing == clip.fileName) {
      await voice.stopPlaying();
      if (mounted) setState(() => _playing = null);
      return;
    }
    setState(() => _playing = clip.fileName);
    await voice.play(
      clip,
      onDone: () {
        if (mounted) setState(() => _playing = null);
      },
    );
  }

  void _removeClip(VoiceClip clip) {
    if (_playing == clip.fileName) widget.voice?.stopPlaying();
    setState(() {
      _clips.remove(clip);
      if (clip.mediaId != null) _removedMedia.add(clip.mediaId!);
      _dirty = true;
    });
    if (clip.mediaId == null) widget.voice?.discard([clip]);
    _saveDraft();
  }

  void _showDraftRestored() {
    final l10n = AppLocalizations.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Text(l10n.editorDraftRestored),
          action: SnackBarAction(label: l10n.editorUndo, onPressed: _undoDraft),
        ),
      );
    });
  }

  /// ITEM-SCR06-11 Undo: drop the draft and go back to the saved state.
  Future<void> _undoDraft() async {
    await _discardPending();
    await widget.drafts.clear();
    final saved = await _savedClips();
    final e = widget.entryId == null
        ? null
        : await widget.reader.byId(widget.entryId!);
    if (!mounted) return;
    _mode = e?.mode ?? widget.mode;
    _mood = e?.mood;
    _createdAt = e?.createdAt.toLocal() ?? _initialTime();
    _title.text = e?.title ?? '';
    _stampedMs = e?.stampedAtMs;
    if (_stampedMs != null) {
      _createdAt = DateTime.fromMillisecondsSinceEpoch(_stampedMs!);
    }
    final media = e == null ? const [] : await widget.reader.media(e.id);
    if (!mounted) return;
    _pen = PageBlocks.decodePen(e?.blocksJson);
    _penPast.clear();
    _penFuture.clear();
    _applyBlocks(
      e == null
          ? [PageBlock(id: _newBlockId(), kind: BlockKind.text)]
          : PageBlocks.load(
              blocksJson: e.blocksJson,
              body: e.body,
              media: [for (final m in media) (id: m.id, kind: m.kind)],
            ),
    );
    await _readSavedPhotos();
    if (!mounted) return;
    setState(() {
      _clips
        ..clear()
        ..addAll(saved);
      _removedMedia.clear();
      _dirty = false;
    });
  }

  Future<void> _saveDraft() async {
    if (!_dirty || _saving) return;
    await widget.drafts.write(
      EditorDraft(
        mode: _mode,
        body: _text.text,
        blocksJson: _blocksJson(),
        stickerJson: _stickerJson,
        layoutId: _look.layoutId,
        frameId: _look.frameId,
        colour: _look.colour,
        createdAt: _createdAt,
        title: _title.text.isEmpty ? null : _title.text,
        stampedAtMs: _stampedMs,
        mood: _mood,
        entryId: widget.entryId,
        voice: [
          for (final c in _pendingClips)
            DraftClip(c.fileName, c.durationMs, c.bytes),
        ],
        photos: _pendingPhotos.values.toList(),
        removedMedia: _removedMedia.toList(),
      ),
    );
  }

  /// The text at the last change; the controller also notifies when only the
  /// cursor moves (focus, taps), which is not an edit.
  String? _lastText;
  String _lastTitle = '';

  void _onText() {
    final changed = _lastText != _text.text;
    _lastText = _text.text;
    // CR-035 Typewriter desk: a light key click for each change.
    if (changed && _desk?.desk == WritingDesk.typewriter) {
      HapticFeedback.selectionClick();
    }
    if (changed) SpaceScene.poke(); // CR-032: the Space holds still

    final parsed = parseTags(_text.text);
    if (parsed.overLimit && !_tagWarned) {
      _tagWarned = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).msgTagLimit)),
      );
    } else if (!parsed.overLimit) {
      _tagWarned = false;
    }
    setState(() {
      _tags = parsed;
      if (_loaded && changed) _dirty = true;
    });
  }

  /// CR-028 ITEM-SCR06-22: prompts by time of day; never AI, never stored.
  String _prompt(AppLocalizations l) {
    final h = _createdAt.hour;
    final set = h < 11
        ? [
            l.editorPromptMorning1,
            l.editorPromptMorning2,
            l.editorPromptMorning3,
            l.editorPromptMorning4,
          ]
        : h < 17
        ? [
            l.editorPromptDay1,
            l.editorPromptDay2,
            l.editorPromptDay3,
            l.editorPromptDay4,
          ]
        : [
            l.editorPromptEvening1,
            l.editorPromptEvening2,
            l.editorPromptEvening3,
            l.editorPromptEvening4,
          ];
    return set[(_promptIndex + _createdAt.day) % set.length];
  }

  void _toggleReason(String word) {
    if (!_loaded) return;
    final has = _tags.tags.any((t) => t.toLowerCase() == word.toLowerCase());
    final text = has
        ? removeTag(_text.text, word)
        : (_text.text.isEmpty ||
                  _text.text.endsWith(' ') ||
                  _text.text.endsWith('\n')
              ? '${_text.text}#$word'
              : '${_text.text} #$word');
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// CR-028 ITEM-SCR06-24: a one-line tip the first time a tool is used.

  Future<void> _tipOnce(
    String id,
    String Function(AppLocalizations) text,
  ) async {
    if (!widget.showTips) return;
    final settings = widget.drafts.settings;
    final seen = (await settings.read(EditorScreen.hintsKey) ?? '')
        .split(',')
        .where((e) => e.isNotEmpty)
        .toSet();
    if (!seen.add(id)) return;
    await settings.write(
      EditorScreen.hintsKey,
      (seen.toList()..sort()).join(','),
    );
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        key: EditorScreen.tipKey,
        content: Text(text(AppLocalizations.of(context))),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _pickMood(int level) => setState(() {
    _mood = level;
    _moodOpen = false;
    _dirty = true;
  });

  /// CR-023: when the user scrolls the page down the mood row and tools
  /// step aside (CR-029: they come back only from the faded buttons).
  /// Only moves made by the user's finger count (they carry drag details);
  /// scrolls the app makes itself (following the cursor) change nothing.
  /// Android check 13/12: a scroll that starts at the top must hide them
  /// too, so every drag update is read, not only the start of a drag.
  bool _onPageScroll(ScrollUpdateNotification n) {
    if (n.depth != 0 || n.dragDetails == null) return false;
    final d = n.scrollDelta ?? 0;
    // CR-029: scrolling back up no longer brings the tools back by itself;
    // the faded buttons do.
    if (d > 2 && n.metrics.pixels > 24 && (_top || _bottom)) {
      setState(() => _top = _bottom = false);
    }
    return false;
  }

  void _setFocus(bool on) {
    if (on) _tipOnce('focus', (l) => l.tipFocus);
    setState(() {
      _focus = on;
      _top = _bottom = true;
    });
    SystemChrome.setEnabledSystemUIMode(
      on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  /// EVT-SCR06-09: past dates only; the time of day is kept.
  Future<void> _pickDate() async {
    final now = widget.clock();
    final picked = await showPastDatePicker(
      context,
      initial: _createdAt.isAfter(now) ? now : _createdAt,
      today: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _createdAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _createdAt.hour,
        _createdAt.minute,
      );
      _stampedMs = null; // CR-029: a picked day replaces the stamp
      _dirty = true;
    });
  }

  /// CR-029 ITEM-SCR06-26: the tick stamps the exact moment; untick goes back
  /// to the moment the page was opened (the suggestion).
  void _toggleStamp() {
    setState(() {
      if (_stampedMs == null) {
        final now = widget.clock();
        _stampedMs = now.millisecondsSinceEpoch;
        _createdAt = now;
      } else {
        _stampedMs = null;
        _createdAt = _openedAt;
      }
      _dirty = true;
    });
  }

  /// CR-029: folds the top and bottom tools when the user starts working in
  /// the page; the faded buttons bring them back.
  void _startWorking() {
    if ((_top || _bottom) && !_focus && !_penMode) {
      setState(() => _top = _bottom = false);
    }
  }

  void _showTop() => setState(() => _top = true);

  void _showToolbar() {
    FocusScope.of(context).unfocus();
    setState(() => _bottom = true);
  }

  /// EVT-SCR06-02.
  Future<void> _save() async {
    if (_saving) return; // double tap → one save
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_mood == null) {
      setState(() => _top = true); // CR-029: show the moods again
      _shake.duration = Motion.of(context, Motion.shake);
      _shake.forward(from: 0);
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgV01)));
      return;
    }
    setState(() => _saving = true);
    final draft = EntryDraft(
      mode: _mode,
      mood: _mood!,
      localDate: localDateKey(_createdAt),
      body: _text.text,
      blocksJson: _blocksJson(),
      stickerJson: _stickerJson,
      layoutId: _look.layoutId,
      frameId: _look.frameId,
      colour: _look.colour,
      tags: _tags.tags,
      createdAt: _createdAt,
      title: _title.text,
      stampedAtMs: _stampedMs,
      addMedia: [
        for (final c in _pendingClips)
          NewMedia(
            kind: 'voice',
            fileName: c.fileName,
            bytes: c.bytes,
            durationMs: c.durationMs,
          ),
        for (final p in _pendingPhotos.values)
          NewMedia(
            id: p.id,
            kind: p.kind,
            fileName: p.fileName,
            bytes: p.bytes,
          ),
      ],
      removeMediaIds: _removedMedia.toList(),
    );
    try {
      final id = widget.entryId;
      final String savedId;
      if (id == null) {
        savedId = await widget.writer.create(draft);
      } else {
        final gone = await widget.writer.update(id, draft);
        await (widget.voice?.media ?? widget.photos?.media)?.delete(gone);
        savedId = id;
      }
      _dirty = false;
      await widget.drafts.clear();
      await widget.analytics.logEvent('gss_core_action', {
        'action': 'entry_saved',
      });
      if (!mounted) return;
      setState(() => _saved = true);
      final wait = Motion.of(context, Motion.check);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      if (mounted) Navigator.of(context).pop(savedId);
    } on Object {
      // MSG-E-12: the draft stays (autosave keeps running).
      _saving = false;
      widget.onSaveError?.call();
      await _saveDraft();
      if (!mounted) return;
      setState(() {});
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgE12)));
    }
  }

  /// EVT-SCR06-07: confirm when there are unsaved changes (MSG-W-02).
  Future<void> _close() async {
    final nav = Navigator.of(context);
    if (!_dirty || await _confirmDiscard()) {
      _dirty = false;
      await _discardPending();
      await widget.drafts.clear();
      if (mounted) nav.pop();
    }
  }

  Future<bool> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: widget.entryId == null ? null : Text(l10n.dialogDiscardEdit),
        content: Text(l10n.msgW02),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.dialogKeepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.dialogDiscardNew),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ml = MaterialLocalizations.of(context);
    final dateLabel = [
      ml.formatMediumDate(_createdAt),
      _stampedMs == null
          ? ml.formatTimeOfDay(TimeOfDay.fromDateTime(_createdAt))
          : stampLabel(_createdAt),
    ].join(' · ');
    final topOpen = _top || _focus || _penMode;
    final length = _text.text.length;
    // CR-023: while the keyboard is up the tools stay out of the way, so the
    // page keeps the room above the keyboard; they come back with it down.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showChrome = !_focus && _top;
    final showTools = !_focus && _bottom && !keyboard;
    final reasonWords = {
      for (final r in EditorScreen.reasons) r(l10n).toLowerCase(),
    };
    final showReasons =
        _loaded &&
        _mood != null &&
        !_moodOpen &&
        _tags.tags.every((t) => reasonWords.contains(t.toLowerCase()));
    final showPrompt = _loaded && widget.entryId == null && _text.text.isEmpty;
    final tools = [
      // T-011: capture tools first; with more than five, the rest sit
      // behind More so each slot keeps a readable label at 360 dp.
      if (_speakOk)
        EditorTool((l) => l.speakTool, GssGlyph.speak, () {
          _tipOnce('speak', (l) => l.tipSpeak);
          _openSpeak();
        }),
      if (widget.voice != null)
        EditorTool((l) => l.editorVoice, GssGlyph.mic, () {
          _tipOnce('voice', (l) => l.tipVoice);
          _openVoice();
        }),
      if (widget.photos != null)
        EditorTool((l) => l.editorPhoto, GssGlyph.photo, () {
          _tipOnce('photos', (l) => l.tipPhotos);
          _addPhotos();
        }),
      EditorTool((l) => l.penTool, GssGlyph.edit, () {
        _enterPen();
        _tipOnce('pen', (l) => l.tipPen);
      }),
      EditorTool(
        (l) => _mode == 'work' ? l.pickerLayouts : l.pickerFrames,
        GssGlyph.layout,
        () {
          _tipOnce('frames', (l) => l.tipFrames);
          _openTemplates();
        },
      ),
      if (widget.stickers != null)
        EditorTool((l) => l.stickerTool, GssGlyph.sticker, () {
          _tipOnce('stickers', (l) => l.tipStickers);
          _openTray();
        }),
      EditorTool((l) => l.blockAdd, GssGlyph.add, _addBlock),
      if (widget.photos != null && widget.scanner != null)
        EditorTool((l) => l.editorScan, GssGlyph.scan, () {
          _tipOnce('scan', (l) => l.tipScan);
          _scan();
        }),
      ...widget.tools,
    ];
    return PopScope(
      canPop: !_dirty && !_penMode,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // Back in pen mode leaves pen mode first (CR-023).
        if (_penMode) {
          _leavePen();
        } else {
          _close();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          // CR-029: title and date line always show; Close, Focus and Save
          // fold into one faded button while the user works in the page.
          toolbarHeight: 100,
          leading: topOpen
              ? IconButton(
                  key: EditorScreen.closeKey,
                  tooltip: l10n.editorClose,
                  onPressed: _close,
                  icon: const GlyphIcon(GssGlyph.close),
                )
              : null,
          titleSpacing: topOpen ? 0 : 16,
          title: _TitleDate(
            title: _title,
            enabled: _loaded,
            stamped: _stampedMs != null,
            dateLabel: dateLabel,
            onStamp: _loaded ? _toggleStamp : null,
            onPickDate: _pickDate,
          ),
          actions: !topOpen
              ? [
                  _FadedToggle(
                    key: EditorScreen.topToggleKey,
                    tooltip: l10n.editorShowTools,
                    onPressed: _showTop,
                  ),
                  const SizedBox(width: 8),
                ]
              : [
                  // CR-023: in pen mode the top bar holds Undo and Redo.
                  if (_penMode) ...[
                    IconButton(
                      key: PenBar.undoKey,
                      tooltip: l10n.inkUndo,
                      onPressed: _penPast.isEmpty ? null : _penUndo,
                      icon: const GlyphIcon(GssGlyph.undo),
                    ),
                    IconButton(
                      key: PenBar.redoKey,
                      tooltip: l10n.penRedo,
                      onPressed: _penFuture.isEmpty ? null : _penRedo,
                      icon: const GlyphIcon(GssGlyph.redo),
                    ),
                  ] else
                    IconButton(
                      key: EditorScreen.focusKey,
                      tooltip: _focus
                          ? l10n.editorFocusOff
                          : l10n.editorFocusOn,
                      onPressed: _loaded ? () => _setFocus(!_focus) : null,
                      icon: GlyphIcon(
                        _focus ? GssGlyph.focusExit : GssGlyph.focus,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TextButton(
                      key: EditorScreen.saveKey,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(64, 48),
                        foregroundColor: _mood == null
                            ? theme.colorScheme.onSurface.withValues(
                                alpha: 0.38,
                              )
                            : null,
                      ),
                      onPressed: _loaded ? _save : null,
                      child: _saved
                          ? const SavedCheck(key: EditorScreen.savedKey)
                          : _saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          // CR-021: a dot while there are unsaved changes.
                          : Badge(
                              key: _dirty ? EditorScreen.unsavedKey : null,
                              isLabelVisible: _dirty,
                              smallSize: 8,
                              offset: const Offset(6, -4),
                              child: Semantics(
                                value: _dirty ? l10n.editorUnsaved : null,
                                child: Text(l10n.editorSave),
                              ),
                            ),
                    ),
                  ),
                ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _Fold(
                // CR-029 (Android check 17/12): the moods fold with the top bar
                // even before one is picked; Save without a mood opens it again.
                show: showChrome,
                child: AnimatedBuilder(
                  animation: _shake,
                  builder: (context, child) {
                    final t = _shake.value;
                    final dx = t == 0 ? 0.0 : 6 * (1 - t) * _wave(t);
                    return Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    );
                  },
                  child: _MoodRow(
                    key: EditorScreen.moodRowKey,
                    mode: _mode,
                    selected: _mood,
                    open: _moodOpen || _mood == null,
                    onPick: _pickMood,
                    onOpen: () => setState(() => _moodOpen = true),
                  ),
                ),
              ),
              // CR-028: reason chips after a mood, Another prompt while empty.
              _Fold(
                show: showChrome && !_penMode && (showReasons || showPrompt),
                child: _PromptBar(
                  reasons: showReasons
                      ? [for (final r in EditorScreen.reasons) r(l10n)]
                      : const [],
                  selected: {for (final t in _tags.tags) t.toLowerCase()},
                  onReason: _toggleReason,
                  onAnotherPrompt: showPrompt
                      ? () => setState(() => _promptIndex++)
                      : null,
                ),
              ),
              Expanded(
                // CR-029: a touch in the page means the user starts working.
                child: Listener(
                  onPointerDown: (e) {
                    _startWorking();
                    _moveLamp(e.localPosition);
                  },
                  onPointerMove: (e) => _moveLamp(e.localPosition),
                  child: _Inked(
                    ink: _pageInk,
                    frame: _ruleFrame,
                    fontFamily: _desk?.fontFamily,
                    // CR-022: background, blocks and stickers scroll as one
                    // page, so a sticker stays where it was put.
                    child: LayoutBuilder(
                      builder: (context, view) {
                        _view = view.biggest;
                        return NotificationListener<ScrollUpdateNotification>(
                          onNotification: _onPageScroll,
                          child: SingleChildScrollView(
                            key: EditorScreen.pageScrollKey,
                            controller: _scroll,
                            physics: _penMode
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            child: ConstrainedBox(
                              key: _pageKey,
                              constraints: BoxConstraints(
                                minHeight: math.max(
                                  view.maxHeight,
                                  _stickerRoom(view.maxWidth),
                                ),
                              ),
                              // CR-023: zoom and pan in pen mode (identity
                              // otherwise, so the page tree never changes).
                              child: Transform(
                                transform: Matrix4.identity()
                                  ..translateByDouble(-_pan.dx, -_pan.dy, 0, 1)
                                  ..scaleByDouble(_zoom, _zoom, 1, 1),
                                child: Stack(
                                  children: [
                                    // CR-023: a tap on the empty page brings the
                                    // tools back and puts the cursor in the text.
                                    Positioned.fill(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        // Touch shortcut only: screen readers
                                        // reach the text field directly.
                                        excludeFromSemantics: true,
                                        onTap: () {
                                          if (_loaded) {
                                            _textFocus.requestFocus();
                                          }
                                        },
                                      ),
                                    ),
                                    if (_pageBackground() case final bg?)
                                      Positioned.fill(
                                        key: EditorScreen.pageBackgroundKey,
                                        child: IgnorePointer(child: bg),
                                      ),
                                    // Ruled frames: rules start at the text
                                    // top, one under each line (Android check
                                    // 13/12: words sat across the rules).
                                    if (_ruleGap case final gap?)
                                      Positioned(
                                        key: EditorScreen.rulesKey,
                                        top: _contentPadding(view.maxWidth).top,
                                        left: 0,
                                        right: 0,
                                        bottom: 0,
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter: RulesPainter(
                                              gap,
                                              color: _desk?.veiled == true
                                                  ? DeskLook.veiledRule
                                                  : const Color(0xFFBFD3F2),
                                              fontSize:
                                                  theme
                                                      .textTheme
                                                      .bodyLarge
                                                      ?.fontSize ??
                                                  16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      key: _contentKey,
                                      padding: _contentPadding(view.maxWidth),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          // Voice chips sit above the text so a new clip stays in view
                                          // while the recorder panel covers the bottom of the page.
                                          if (_clips.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 12,
                                              ),
                                              child: Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: [
                                                  for (final c in _clips)
                                                    VoiceChip(
                                                      key: ValueKey(
                                                        'editor.voice.${c.fileName}',
                                                      ),
                                                      clip: c,
                                                      playing:
                                                          _playing ==
                                                          c.fileName,
                                                      onPlay: () =>
                                                          _playClip(c),
                                                      onRemove: () =>
                                                          _removeClip(c),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          BlockList(
                                            blocks: _blocks,
                                            leadId: _leadId,
                                            enabled: _loaded,
                                            onChanged: _onBlocks,
                                            leadText: () => _text.text,
                                            newId: _newBlockId,
                                            marker: widget.bullet,
                                            onDefaultMarker:
                                                widget.onDefaultBullet,
                                            // CR-023: words sit straight on the page,
                                            // with no box around them.
                                            leadField: Padding(
                                              padding: EdgeInsets.symmetric(
                                                vertical: _ruleGap == null
                                                    ? 4
                                                    : 0,
                                              ),
                                              child: TextField(
                                                key: EditorScreen.textKey,
                                                controller: _text,
                                                focusNode: _textFocus,
                                                enabled: _loaded,
                                                maxLines: null,
                                                // CR-023: a lone text fills the page; with more blocks it
                                                // keeps only its own lines, so blocks follow it closely.
                                                minLines: _blocks.length > 1
                                                    ? 2
                                                    : 8,
                                                keyboardType:
                                                    TextInputType.multiline,
                                                textCapitalization:
                                                    TextCapitalization
                                                        .sentences,
                                                inputFormatters: [
                                                  LengthLimitingTextInputFormatter(
                                                    EditorScreen.maxChars,
                                                  ),
                                                ],
                                                style: ruledStyle(
                                                  theme.textTheme.bodyLarge
                                                      ?.copyWith(
                                                        fontFamily:
                                                            _desk?.fontFamily,
                                                        color: _desk?.ink,
                                                      ),
                                                  _ruleGap,
                                                ),
                                                decoration: InputDecoration(
                                                  border: InputBorder.none,
                                                  // On ruled pages the first
                                                  // line starts at the text top.
                                                  isDense: _ruleGap != null,
                                                  contentPadding:
                                                      _ruleGap == null
                                                      ? null
                                                      : EdgeInsets.zero,
                                                  hintStyle: _desk == null
                                                      ? null
                                                      : TextStyle(
                                                          color: _desk!.ink
                                                              .withValues(
                                                                alpha: .55,
                                                              ),
                                                        ),
                                                  hintText:
                                                      widget.entryId == null
                                                      ? _prompt(l10n)
                                                      : l10n.editorPlaceholder,
                                                ),
                                              ),
                                            ),
                                          ),
                                          ..._photoSection(l10n, theme),
                                          if (_tags.tags.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 12,
                                              ),
                                              child: Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: [
                                                  for (final t in _tags.tags)
                                                    InputChip(
                                                      key: EditorScreen.tagKey(
                                                        t,
                                                      ),
                                                      label: Text(
                                                        l10n.editorTagChip(t),
                                                      ),
                                                      deleteIcon:
                                                          const GlyphIcon(
                                                            GssGlyph.close,
                                                            size: 18,
                                                          ),
                                                      onDeleted: () =>
                                                          _text.text =
                                                              removeTag(
                                                                _text.text,
                                                                t,
                                                              ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    // CR-038: while a tray sticker is
                                    // dragged the whole page takes the drop.
                                    Positioned.fill(
                                      child: DragTarget<String>(
                                        onAcceptWithDetails: (d) =>
                                            _dropSticker(d.data, d.offset),
                                        builder: (context, _, _) => SizedBox(
                                          key: _stickerAreaKey,
                                          child: _trayDragging
                                              ? const ColoredBox(
                                                  color: Colors.transparent,
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                    if (_stickers.isNotEmpty)
                                      Positioned.fill(
                                        child: StickerLayer(
                                          key: EditorScreen.stickerLayerKey,
                                          stickers: _stickers,
                                          builder: (id) =>
                                              switch (freePhotoMedia(id)) {
                                                final m? => FreePhotoView(
                                                  bytes: _photoBytes[m],
                                                ),
                                                null => stickerArt(id),
                                              },
                                          onChanged: _onStickers,
                                          removeLabel: l10n.stickerRemoveHint,
                                          flipLabel: l10n.stickerFlip,
                                          onMove: (_, g) {
                                            final hot = _overTray(g);
                                            if (hot != _trayHot) {
                                              setState(() => _trayHot = hot);
                                            }
                                          },
                                          onDrop: (id, g) {
                                            final away = _overTray(g);
                                            if (_trayHot) {
                                              setState(() => _trayHot = false);
                                            }
                                            if (!away) return false;
                                            final photo = _stickers.any(
                                              (x) =>
                                                  x.id == id &&
                                                  isFreePhoto(x.stickerId),
                                            );
                                            setState(() {
                                              _stickers = [
                                                for (final x in _stickers)
                                                  if (x.id != id) x,
                                              ];
                                              _dirty = true;
                                            });
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      photo
                                                          ? l10n.photoBackToGrid
                                                          : l10n.stickerPutAway,
                                                    ),
                                                  ),
                                                );
                                            return true;
                                          },
                                          labelOf: (id) => isFreePhoto(id)
                                              ? l10n.photoFreeLabel
                                              : stickerName(l10n, id),
                                        ),
                                      ),
                                    // CR-039: the red date stamp on paper
                                    // pages, bottom left, off the text.
                                    if (_desk case DeskLook(
                                      desk: WritingDesk.paper,
                                      :final style,
                                    ))
                                      Positioned(
                                        left: style == DiaryStyle.bullet
                                            ? 30
                                            : 16,
                                        bottom: 14,
                                        child: DateStamp(date: _createdAt),
                                      ),
                                    // CR-035: the pressed flower (Keepsake)
                                    // and the fountain pen (Notebook) rest
                                    // at the end of the page, off the text.
                                    if (_desk case DeskLook(
                                      desk: WritingDesk.paper,
                                      style: DiaryStyle.keepsake,
                                    ))
                                      const Positioned(
                                        right: 12,
                                        bottom: 12,
                                        child: VellumFlower(),
                                      ),
                                    if (_desk case DeskLook(
                                      desk: WritingDesk.paper,
                                      style: DiaryStyle.notebook,
                                    ))
                                      // CR-054: the resting pen is also a
                                      // way in to handwriting (Pen tool).
                                      Positioned(
                                        right: 7,
                                        bottom: 9,
                                        child: Semantics(
                                          button: true,
                                          label: l10n.penTool,
                                          excludeSemantics: true,
                                          child: GestureDetector(
                                            key: EditorScreen.nibKey,
                                            behavior: HitTestBehavior.opaque,
                                            onTap: _penMode
                                                ? null
                                                : () {
                                                    _enterPen();
                                                    _tipOnce(
                                                      'pen',
                                                      (l) => l.tipPen,
                                                    );
                                                  },
                                            child: const SizedBox(
                                              width: 48,
                                              height: 64,
                                              child: Center(child: PenNib()),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (_pen.isNotEmpty || _penMode)
                                      Positioned.fill(
                                        child: PagePenLayer(
                                          strokes: _pen,
                                          onChanged: _setPen,
                                          ink:
                                              _pageInk ??
                                              theme
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.color ??
                                              Brand.navy,
                                          label: l10n.penLayer(_pen.length),
                                          active: _penMode,
                                          tool: _penTool,
                                          pen: _penColour,
                                          width: _penWidth,
                                          selection: _penSel,
                                          onSelection: (s) =>
                                              setState(() => _penSel = s),
                                          onTwoFinger: _onTwoFinger,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (length >= EditorScreen.counterFrom && !_focus)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      l10n.editorCharCount(length, EditorScreen.maxChars),
                      key: EditorScreen.counterKey,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                ),
              if (_speakOpen && widget.dictation != null)
                SpeakBar(
                  key: EditorScreen.speakBarKey,
                  port: widget.dictation!,
                  locale: _speakLocale,
                  mic: widget.voice?.mic,
                  onPhrase: _speakPhrase,
                  onClose: () => setState(() => _speakOpen = false),
                )
              else if (_voiceOpen && widget.voice != null)
                VoicePanel(
                  service: widget.voice!,
                  onClip: _addClip,
                  onClose: () => setState(() => _voiceOpen = false),
                )
              else if (_penMode)
                PenBar(
                  key: EditorScreen.penBarKey,
                  tool: _penTool,
                  eraseArea: _eraseArea,
                  colour: _penColour,
                  width: _penWidth,
                  ink:
                      _pageInk ??
                      theme.textTheme.bodyLarge?.color ??
                      Brand.navy,
                  hasSelection: _penSel.isNotEmpty,
                  zoom: _zoom,
                  onTool: _pickPenTool,
                  onColour: (c) => setState(() {
                    if (_penTool == PenTool.highlighter) {
                      _markerColour = c;
                    } else {
                      _inkColour = c;
                    }
                  }),
                  onWidth: (w) => setState(() => _penWidth = w),
                  onDelete: _deleteSelection,
                  onResetZoom: () => setState(() {
                    _zoom = 1;
                    _pan = Offset.zero;
                  }),
                  onDone: _leavePen,
                )
              else if (_trayOpen && widget.stickers != null)
                StickerTray(
                  key: _trayKey,
                  shop: widget.stickers!,
                  hot: _trayHot,
                  onAdd: _placeSticker,
                  onAll: _addSticker,
                  onClose: () => setState(() => _trayOpen = false),
                  onDragging: (on) => setState(() => _trayDragging = on),
                )
              else if (tools.isNotEmpty) ...[
                _Fold(
                  show: showTools,
                  child: _Toolbar(key: EditorScreen.toolbarKey, tools: tools),
                ),
                // CR-029 ITEM-SCR06-28: the folded toolbar is one faded button.
                if (!showTools && !_focus)
                  _FadedToggle(
                    key: EditorScreen.bottomToggleKey,
                    tooltip: l10n.editorShowToolbar,
                    onPressed: _showToolbar,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Text area of the page. A framed page keeps its text inside the
  /// frame's content area, as Page view and export do (page_render), so
  /// the frame art never covers the words.
  EdgeInsets _contentPadding(double w) {
    final i = _frame?.contentInsets;
    if (i == null) {
      // CR-023: on a wide screen the lines stop at maxLine, centred.
      final side = math.max(20.0, (w - EditorScreen.maxLine) / 2);
      // CR-039: room at the end of a paper page for the date stamp, so it
      // never sits on the last line, a photo or the Add photo row.
      final stamp = _desk?.desk == WritingDesk.paper;
      return EdgeInsets.fromLTRB(side, 4, side, stamp ? 96 : 24);
    }
    final h0 = w * 4 / 3;
    return EdgeInsets.fromLTRB(
      w * i.left,
      h0 * i.top,
      w * i.right,
      h0 * i.bottom,
    );
  }

  /// Rule gap of a ruled frame at the page's width, or null.
  double? get _ruleGap =>
      _view.width <= 0 ? null : _ruleFrame?.ruleGap(_view.width);

  /// Ruled frames, or the ruled paper of the desk (CR-035).
  FrameFamily? get _ruleFrame =>
      _frame ?? (_desk?.ruled == true ? FrameFamily.notebook : null);

  /// CR-035: the desk paper of a personal page with no frame and no colour.
  DeskLook? get _desk {
    if (_mode == 'work' || _frame != null) return null;
    if (colourById(_look.colour) != null) return null;
    return DeskLook.of(
      widget.style?.value ?? DiaryStyle.classic,
      widget.desk?.value ?? WritingDesk.paper,
      night: NightBackdropTransitions.isOn(context),
    );
  }

  /// Night lamp: last touch on the page, in page coordinates.
  Offset? _lampAt;

  void _moveLamp(Offset local) {
    if (_desk?.desk != WritingDesk.lamp) return;
    final y = _scroll.hasClients ? _scroll.offset : 0.0;
    setState(() => _lampAt = local + Offset(0, y));
  }

  FrameFamily? get _frame => _mode == 'work' ? null : frameById(_look.frameId);

  /// Text colour with ≥ 4.5:1 contrast on the chosen page (null = theme).
  Color? get _pageInk {
    if (_mode == 'work') return null;
    return colourById(_look.colour)?.onColor ?? _frame?.onColor ?? _desk?.ink;
  }

  /// Personal pages: the frame family painted behind the page, in the chosen
  /// page colour; a colour alone fills the page (ITEM-SCR07-03/04).
  Widget? _pageBackground() {
    if (_mode == 'work') return null;
    final colour = colourById(_look.colour);
    final frame = _frame;
    if (frame != null) {
      return CustomPaint(
        painter: FramePainter(frame, base: colour?.color, rules: false),
      );
    }
    if (colour != null) return ColoredBox(color: colour.color);
    if (_desk case final d?) return DeskPaper(look: d, lampAt: _lampAt);
    return null;
  }

  static double _wave(double t) {
    const cycles = 3;
    final x = (t * cycles * 2) % 2;
    return x < 1 ? (x * 2 - 1) : (3 - x * 2);
  }
}

/// ITEM-SCR06-04: 5 chips, colour + word (RULE-01), 48 dp targets.
class _MoodRow extends StatelessWidget {
  const _MoodRow({
    super.key,
    required this.mode,
    required this.selected,
    required this.open,
    required this.onPick,
    required this.onOpen,
  });
  final String mode;
  final int? selected;

  /// CR-023: false shows only the picked mood as one small chip.
  final bool open;
  final ValueChanged<int> onPick;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final picked = selected;
    if (!open && picked != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            button: true,
            hint: l10n.editorMoodChange,
            child: InkWell(
              key: EditorScreen.moodChipKey,
              borderRadius: BorderRadius.circular(999),
              onTap: onOpen,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Brand.mood(picked).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Brand.mood(picked),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            moodWord(l10n, mode, picked),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(width: 4),
                          const GlyphIcon(GssGlyph.chevronDown, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var level = 1; level <= 5; level++)
            Semantics(
              selected: selected == level,
              button: true,
              child: InkWell(
                key: EditorScreen.moodKey(level),
                borderRadius: BorderRadius.circular(999),
                onTap: () => onPick(level),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: selected == level
                        ? Brand.mood(level).withValues(alpha: 0.28)
                        : null,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Brand.mood(level),
                      width: selected == level ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Brand.mood(level),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        moodWord(l10n, mode, level),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: selected == level
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// ITEM-SCR06-08: labelled 56 dp buttons; labels wrap at large font, never hidden.
/// CR-023: folds a bar away (height to zero) and back, without moving the
/// page under the user's finger more than the bar's own height.
class _Fold extends StatelessWidget {
  const _Fold({required this.show, required this.child});
  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedAlign(
        duration: Motion.of(context, Motion.fold),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        heightFactor: show ? 1 : 0,
        child: show ? child : ExcludeSemantics(child: child),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({super.key, required this.tools});
  final List<EditorTool> tools;

  static const slots = 5;
  static const moreKey = ValueKey('editor.tools.more');

  Future<void> _more(BuildContext context, List<EditorTool> rest) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<EditorTool>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in rest)
              ListTile(
                leading: GlyphIcon(t.glyph),
                title: Text(t.label(l10n)),
                onTap: () => Navigator.pop(c, t),
              ),
          ],
        ),
      ),
    );
    picked?.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = tools.length <= slots ? tools : tools.take(slots - 1);
    final rest = tools.length <= slots
        ? const <EditorTool>[]
        : tools.skip(slots - 1).toList();
    Widget slot(String label, GssGlyph glyph, VoidCallback onTap, {Key? key}) =>
        Expanded(
          child: InkWell(
            key: key,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GlyphIcon(glyph),
                  Text(label, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        );
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            for (final t in shown) slot(t.label(l10n), t.glyph, t.onTap),
            if (rest.isNotEmpty)
              slot(
                l10n.editorMore,
                GssGlyph.more,
                () => _more(context, rest),
                key: moreKey,
              ),
          ],
        ),
      ),
    );
  }
}

/// Block text on a coloured or framed page uses the page's ink colour.
class _Inked extends StatelessWidget {
  const _Inked({
    required this.ink,
    required this.child,
    this.frame,
    this.fontFamily,
  });
  final Color? ink;

  /// CR-035 Typewriter desk face.
  final String? fontFamily;
  final Widget child;

  /// Ruled frames: body text lines match the rule gap at this width.
  final FrameFamily? frame;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => _themed(context, frame?.ruleGap(box.maxWidth)),
  );

  Widget _themed(BuildContext context, double? ruleGap) {
    final c = ink;
    final theme = Theme.of(context);
    // Always a Theme, so picking a frame never rebuilds the page's state.
    var text = c == null
        ? theme.textTheme
        : theme.textTheme.apply(bodyColor: c, displayColor: c);
    if (fontFamily case final f?) text = text.apply(fontFamily: f);
    if (ruleGap != null) {
      text = text.copyWith(bodyLarge: ruledStyle(text.bodyLarge, ruleGap));
    }
    return Theme(
      data: theme.copyWith(textTheme: text),
      child: child,
    );
  }
}

/// CR-028 ITEM-SCR06-22/23: a quiet row under the mood: reason chips and the
/// Another prompt button.
class _PromptBar extends StatelessWidget {
  const _PromptBar({
    required this.reasons,
    required this.selected,
    required this.onReason,
    required this.onAnotherPrompt,
  });

  final List<String> reasons;
  final Set<String> selected;
  final ValueChanged<String> onReason;
  final VoidCallback? onAnotherPrompt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final another = onAnotherPrompt == null
        ? null
        : TextButton(
            key: EditorScreen.anotherPromptKey,
            onPressed: onAnotherPrompt,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(l10n.editorAnotherPrompt),
          );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: reasons.isEmpty
                    ? const SizedBox(height: 40)
                    : Text(
                        l10n.editorReasons,
                        key: EditorScreen.reasonsKey,
                        style: theme.textTheme.labelMedium,
                      ),
              ),
              ?another,
            ],
          ),
          if (reasons.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < reasons.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        key: EditorScreen.reasonKey(i),
                        label: Text(reasons[i]),
                        selected: selected.contains(reasons[i].toLowerCase()),
                        onSelected: (_) => onReason(reasons[i]),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// CR-029: `9:42:07.53 PM`, the stamped time to the hundredth of a second.
String stampLabel(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  String two(int v) => v.toString().padLeft(2, '0');
  final cs = t.millisecond ~/ 10;
  return '$h:${two(t.minute)}:${two(t.second)}.${two(cs)} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// CR-029 ITEM-SCR06-25/26: page title and the date line with its tick.
class _TitleDate extends StatelessWidget {
  const _TitleDate({
    required this.title,
    required this.enabled,
    required this.stamped,
    required this.dateLabel,
    required this.onStamp,
    required this.onPickDate,
  });

  final TextEditingController title;
  final bool enabled;
  final bool stamped;
  final String dateLabel;
  final VoidCallback? onStamp;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: EditorScreen.titleKey,
          controller: title,
          enabled: enabled,
          maxLines: 1,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(80)],
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          // 48 dp tall so the whole line is an easy tap target (NFR-ENV-02).
          decoration: InputDecoration(
            hintText: l10n.editorTitleHint,
            semanticCounterText: l10n.editorTitleLabel,
            border: InputBorder.none,
            isDense: true,
            // Starts where the tick box below starts, so the two line up.
            contentPadding: const EdgeInsets.fromLTRB(15, 13, 0, 13),
            constraints: const BoxConstraints(minHeight: 48),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: l10n.editorStamp,
              child: Checkbox(
                key: EditorScreen.stampKey,
                value: stamped,
                onChanged: onStamp == null ? null : (_) => onStamp!(),
              ),
            ),
            Flexible(
              child: TextButton(
                key: EditorScreen.dateKey,
                onPressed: onPickDate,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(48, 48),
                  textStyle: theme.textTheme.labelLarge,
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(dateLabel)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// CR-029 ITEM-SCR06-27/28: a faded round button that stands for folded tools.
class _FadedToggle extends StatelessWidget {
  const _FadedToggle({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      heightFactor: 1,
      child: Opacity(
        opacity: 0.55,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: scheme.surfaceContainerHighest,
            minimumSize: const Size(48, 48),
          ),
          icon: const GlyphIcon(GssGlyph.more),
        ),
      ),
    );
  }
}

/// CR-030: a tick that draws itself in 0.45 s when a page is saved, so the
/// person sees the save worked before the editor closes. With animations off
/// it is drawn at once.
class SavedCheck extends StatelessWidget {
  const SavedCheck({super.key});

  @override
  Widget build(BuildContext context) {
    final colour = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: AppLocalizations.of(context).editorSaved,
      liveRegion: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: Motion.reduced(context) ? 1 : 0, end: 1),
        duration: Motion.of(context, Motion.check),
        curve: Motion.enter,
        builder: (context, t, _) => CustomPaint(
          size: const Size.square(24),
          painter: _CheckPainter(t, colour),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.colour);
  final double t;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .18, size.height * .54)
      ..lineTo(size.width * .42, size.height * .76)
      ..lineTo(size.width * .84, size.height * .28);
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.colour != colour;
}
