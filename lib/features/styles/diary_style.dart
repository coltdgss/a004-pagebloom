// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// How Today, the page and the review screens look (A004-CR-035). Picked in
/// SCR-13 Appearance > Diary style, stored in TBL-07 `diary.style`. Works with
/// every Space; patterns come from the UI/UX Knowledge Base group diary3d.
enum DiaryStyle {
  /// The look before CR-035: clean cards.
  classic('classic'),

  /// A notebook you decorate, a mood jar of marbles
  /// (diary3d/tu-trang-tri-bia-so, diary3d/lo-tam-trang-bang-bi-thuy-tinh).
  notebook('notebook'),

  /// Polaroids that develop, a date stamp
  /// (diary3d/lac-polaroid-cho-anh-hien-hinh, diary3d/dong-dau-ngay-thang).
  keepsake('keepsake'),

  /// The week as a bullet journal page (diary3d/trang-tuan-kieu-bullet-journal).
  bullet('bullet');

  const DiaryStyle(this.id);
  final String id;

  static DiaryStyle fromId(String? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => classic);
}

String diaryStyleName(AppLocalizations l, DiaryStyle s) => switch (s) {
  DiaryStyle.classic => l.diaryStyleClassic,
  DiaryStyle.notebook => l.diaryStyleNotebook,
  DiaryStyle.keepsake => l.diaryStyleKeepsake,
  DiaryStyle.bullet => l.diaryStyleBullet,
};

String diaryStyleHint(AppLocalizations l, DiaryStyle s) => switch (s) {
  DiaryStyle.classic => l.diaryStyleClassicHint,
  DiaryStyle.notebook => l.diaryStyleNotebookHint,
  DiaryStyle.keepsake => l.diaryStyleKeepsakeHint,
  DiaryStyle.bullet => l.diaryStyleBulletHint,
};

/// The chosen style; the whole app listens so a pick shows at once.
class DiaryStyleSetting extends ValueNotifier<DiaryStyle> {
  DiaryStyleSetting([super.value = DiaryStyle.classic]);

  static const key = 'diary.style';

  Future<void> load(SettingsRepository settings) async =>
      value = DiaryStyle.fromId(await settings.read(key));

  Future<void> choose(SettingsRepository settings, DiaryStyle s) async {
    value = s;
    await settings.write(key, s.id);
  }
}

/// The handwriting face used by the paper styles (Caveat, OFL, bundled).
const handFont = 'PagebloomHand';
