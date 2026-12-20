import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_before_thirty/core/database/app_database.dart';
import 'package:thirty_before_thirty/core/sync/cloud_store.dart';
import 'package:thirty_before_thirty/core/sync/sync_engine.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/milestone.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_category_repository.dart';
import 'package:thirty_before_thirty/features/goals/repository/sqlite_goal_repository.dart';
import 'package:thirty_before_thirty/features/settings/models/app_settings.dart';
import 'package:thirty_before_thirty/features/settings/repository/settings_repository.dart';

import '../helpers/fakes.dart';
import '../helpers/test_db.dart';

/// One shared "account" in the cloud.
class FakeCloud {
  final Map<String, Map<String, Map<String, Object?>>> collections = {};
  Map<String, Object?>? meta;
  final List<FakeDeviceStore> devices = [];
}

/// What one device sees: writes reach the other devices' watchers.
class FakeDeviceStore implements CloudStore {
  FakeDeviceStore(this.cloud, {this.identity = 'fake'}) {
    cloud.devices.add(this);
  }
  final FakeCloud cloud;
  final Map<String, List<void Function(List<CloudChange>)>> watchers = {};

  @override
  final String identity;

  void _broadcast(String collection, CloudChange change) {
    for (final d in cloud.devices) {
      if (identical(d, this)) continue;
      for (final w in d.watchers[collection] ?? const []) {
        w([change]);
      }
    }
  }

  @override
  Future<List<CloudDoc>> list(String collection) async => [
    for (final e in (cloud.collections[collection] ?? {}).entries) CloudDoc(e.key, Map.of(e.value)),
  ];

  @override
  Future<void> put(String collection, String id, Map<String, Object?> data) async {
    cloud.collections.putIfAbsent(collection, () => {})[id] = Map.of(data);
    _broadcast(collection, CloudChange(id: id, removed: false, data: Map.of(data)));
  }

  @override
  Future<void> remove(String collection, String id) async {
    cloud.collections[collection]?.remove(id);
    _broadcast(collection, CloudChange(id: id, removed: true));
  }

  @override
  Future<Map<String, Object?>?> getMeta() async => cloud.meta == null ? null : Map.of(cloud.meta!);

  @override
  Future<void> setMeta(Map<String, Object?> data) async => cloud.meta = Map.of(data);

  @override
  void watch(String collection, void Function(List<CloudChange>) onChange) =>
      watchers.putIfAbsent(collection, () => []).add(onChange);

  @override
  bool get canDownload => false;

  @override
  Future<bool> download(Uint8List bytes, String fileName, String mimeType) async => false;
}

class MemorySettings implements SettingsRepository {
  AppSettings value = const AppSettings();
  @override
  AppSettings load() => value;
  @override
  Future<void> save(AppSettings settings) async => value = settings;
}

class Device {
  Device._(this.db, this.engine, this.images, this.settings);
  final AppDatabase db;
  final SyncEngine engine;
  final FakeImageStorage images;
  final MemorySettings settings;

  SqliteGoalRepository get goals => SqliteGoalRepository(db);

  static Future<Device> open(FakeCloud cloud) async {
    final db = await openTestDatabase();
    final images = FakeImageStorage();
    final settings = MemorySettings();
    final engine = SyncEngine(database: db, settings: settings, images: images, store: FakeDeviceStore(cloud));
    return Device._(db, engine, images, settings);
  }
}

void main() {
  final now = DateTime(2026, 12, 16, 9);
  Goal goal(String id, String title) => Goal(id: id, title: title, createdAt: now, updatedAt: now);

  late FakeCloud cloud;
  setUp(() => cloud = FakeCloud());

  test('a second device gets everything, without doubling starter categories', () async {
    final phone = await Device.open(cloud);
    await phone.engine.start();
    await phone.goals.saveGoal(goal('g1', 'Climb Mt. Pulag'));
    await phone.goals.saveMilestone(
      Milestone(id: 'm1', goalId: 'g1', title: 'Book the permit', createdAt: now, updatedAt: now),
    );
    await phone.engine.flush();

    final tablet = await Device.open(cloud);
    await tablet.engine.start();
    final goals = await tablet.goals.getGoals();
    expect(goals.single.title, 'Climb Mt. Pulag');
    expect(await tablet.goals.getMilestones('g1'), hasLength(1));
    expect(await SqliteCategoryRepository(tablet.db).getCategories(), hasLength(8));
  });

  test('edits and deletions reach the other device while both are open', () async {
    final phone = await Device.open(cloud);
    await phone.engine.start();
    await phone.goals.saveGoal(goal('g1', 'Learn to swim'));
    await phone.engine.flush();
    final tablet = await Device.open(cloud);
    await tablet.engine.start();

    final g = (await tablet.goals.getGoals()).single;
    await tablet.goals.saveGoal(g.copyWith(title: 'Learn to swim 1 km'));
    await tablet.engine.flush();
    await phone.engine.flush();
    expect((await phone.goals.getGoals()).single.title, 'Learn to swim 1 km');

    await phone.goals.deleteGoal('g1');
    await phone.engine.flush();
    await tablet.engine.flush();
    expect(await tablet.goals.getGoals(), isEmpty);
  });

  test('changes made while away are merged on the next start', () async {
    final phone = await Device.open(cloud);
    await phone.engine.start();
    await phone.goals.saveGoal(goal('g1', 'Run a 10k'));
    await phone.engine.flush();
    final tablet = await Device.open(cloud);
    await tablet.engine.start();

    // Tablet goes offline: it is closed, phone keeps writing.
    await tablet.engine.dispose();
    cloud.devices.removeWhere((d) => identical(d, tablet.engine.store));
    await phone.goals.saveGoal(goal('g2', 'Visit Batanes'));
    await phone.engine.flush();

    final reopened = SyncEngine(
      database: tablet.db,
      settings: tablet.settings,
      images: tablet.images,
      store: FakeDeviceStore(cloud),
    );
    await reopened.start();
    expect((await tablet.goals.getGoals()).map((g) => g.title), containsAll(['Run a 10k', 'Visit Batanes']));
  });

  test('photos and settings travel too', () async {
    final phone = await Device.open(cloud);
    await phone.engine.start();
    final big = Uint8List.fromList(List.generate(300000, (i) => i % 251)); // needs several chunks
    await phone.images.writeBytes('p1.jpg', big);
    await phone.settings.save(phone.settings.load().copyWith(displayName: 'Ana'));
    await phone.engine.flush();

    final tablet = await Device.open(cloud);
    await tablet.engine.start();
    expect(await tablet.images.readBytes('p1.jpg'), big);
    expect(tablet.settings.load().displayName, 'Ana');
  });

  test('signing in later merges what was written before, signing out stops syncing', () async {
    final laptop = await Device.open(cloud);
    final engine = SyncEngine(database: laptop.db, settings: laptop.settings, images: laptop.images);
    await engine.start();
    expect(engine.status.value, SyncStatus.off);
    await laptop.goals.saveGoal(goal('g1', 'Learn to cook sinigang'));

    await engine.attach(FakeDeviceStore(cloud));
    expect(engine.status.value, SyncStatus.synced);
    expect(cloud.collections['goals']!.keys, contains('g1'));

    await engine.detach();
    expect(engine.status.value, SyncStatus.off);
    await laptop.goals.saveGoal(goal('g2', 'Written while signed out'));
    await engine.flush();
    expect(cloud.collections['goals']!.keys, isNot(contains('g2')));
  });

  test('switching to another account on the same device sends everything there', () async {
    final phone = await Device.open(cloud);
    await phone.engine.start();
    await phone.goals.saveGoal(goal('g1', 'Try surfing in La Union'));
    await phone.engine.flush();

    final otherCloud = FakeCloud();
    final switched = SyncEngine(
      database: phone.db,
      settings: phone.settings,
      images: phone.images,
      store: FakeDeviceStore(otherCloud, identity: 'other-account'),
    );
    await switched.start();
    expect(otherCloud.collections['goals']!.keys, contains('g1'));
  });
}
