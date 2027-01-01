// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart';

// Tables TBL-01..08 (docs/spec/joryu/35_table-definitions.md). Codes are stored as text.

/// TBL-01 entry. Soft delete via deleted_at (Trash 30 days, BAT-02).
@DataClassName('EntryRow')
@TableIndex(name: 'idx_entry_local_date', columns: {#localDate})
@TableIndex(name: 'idx_entry_deleted_at', columns: {#deletedAt})
class Entries extends Table {
  @override
  String get tableName => 'entry';

  TextColumn get id => text()(); // UUIDv7
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get localDate => text()(); // yyyy-MM-dd in the user's zone
  TextColumn get mode => text()(); // CODE-MODE: work | personal
  // ignore: recursive_getters (Drift CHECK idiom)
  IntColumn get mood => integer().check(mood.isBetweenValues(1, 5))();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get layoutId => text().nullable()();
  TextColumn get frameId => text().nullable()();
  TextColumn get colour => text().nullable()();
  TextColumn get stickerJson => text().nullable()();
  // v2 (CR-016): ordered blocks as JSON; null = page saved before blocks.
  TextColumn get blocksJson => text().nullable()();
  // v3 (CR-020): line tree branch; null = No branch. Deleting a branch keeps
  // its pages (set null).
  TextColumn get branchId => text().nullable().references(
    Branches,
    #id,
    onDelete: KeyAction.setNull,
  )();
  // v4 (CR-029): page title (null = cards use the first line) and the exact
  // moment the user ticked the date, in milliseconds since epoch.
  TextColumn get title => text().nullable()();
  IntColumn get stampedAtMs => integer().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// TBL-02 media_item.
@DataClassName('MediaItemRow')
@TableIndex(name: 'idx_media_item_entry', columns: {#entryId})
class MediaItems extends Table {
  @override
  String get tableName => 'media_item';

  TextColumn get id => text()();
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()(); // CODE-MEDIA: photo | scan | voice
  TextColumn get fileName => text()();
  IntColumn get durationMs => integer().nullable()();
  IntColumn get bytes => integer()();
  IntColumn get slot => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// TBL-03 tag.
@DataClassName('TagRow')
class Tags extends Table {
  @override
  String get tableName => 'tag';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

/// TBL-04 entry_tag.
@DataClassName('EntryTagRow')
@TableIndex(name: 'idx_entry_tag_tag', columns: {#tagId})
class EntryTags extends Table {
  @override
  String get tableName => 'entry_tag';

  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId =>
      integer().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {entryId, tagId};
}

/// TBL-05 template_state.
@DataClassName('TemplateStateRow')
class TemplateStates extends Table {
  @override
  String get tableName => 'template_state';

  TextColumn get templateId => text()();
  TextColumn get packId => text().nullable()();
  DateTimeColumn get unlockedAt => dateTime().nullable()();
  TextColumn get source =>
      text()(); // CODE-UNLOCK: bundled | rewarded | purchase

  @override
  Set<Column> get primaryKey => {templateId};
}

/// TBL-06 profile (single row, id = 1).
@DataClassName('ProfileRow')
class Profiles extends Table {
  @override
  String get tableName => 'profile';

  // ignore: recursive_getters (Drift CHECK idiom)
  IntColumn get id => integer().check(id.equals(1))();
  TextColumn get displayName => text().nullable()();
  TextColumn get avatarKind => text().nullable()(); // CODE-AVATAR
  TextColumn get avatarRef => text().nullable()();
  TextColumn get mainMode => text().nullable()(); // CODE-MODE

  @override
  Set<Column> get primaryKey => {id};
}

/// TBL-07 settings (key/value).
@DataClassName('SettingRow')
class Settings extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// TBL-08 entitlement.
@DataClassName('EntitlementRow')
class Entitlements extends Table {
  @override
  String get tableName => 'entitlement';

  TextColumn get sku => text()();
  TextColumn get state => text()();
  TextColumn get purchaseTokenHash => text().nullable()();
  DateTimeColumn get verifiedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {sku};
}

/// TBL-09 branch (CR-020): user branches of the line tree, two levels.
@DataClassName('BranchRow')
class Branches extends Table {
  @override
  String get tableName => 'branch';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get colour => text().nullable()(); // page colour id (CR-008)
  TextColumn get parentId => text().nullable().references(
    Branches,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get sort => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
