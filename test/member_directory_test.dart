import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:junior_gym/core/state/member_directory.dart';
import 'package:junior_gym/core/utils/data_refresh_bus.dart';
import 'package:junior_gym/models/enums.dart';
import 'package:junior_gym/models/member.dart';
import 'package:junior_gym/services/member_service.dart';

class _FakeService extends Fake implements MemberService {
  _FakeService(this.onGetMembers);
  Future<List<Member>> Function() onGetMembers;
  int calls = 0;

  @override
  Future<List<Member>> getMembers({Gender? gender}) {
    calls++;
    return onGetMembers();
  }
}

Member _member(String id) => Member(
      id: id,
      fullName: 'Member $id',
      whatsAppNumber: '+201001234567',
      gender: Gender.female,
      createdAt: DateTime(2026, 1, 1),
      subscriptionHistory: const [],
    );

void main() {
  late DataRefreshBus bus;
  late MemberDirectory directory;

  setUp(() => bus = DataRefreshBus());
  tearDown(() {
    directory.dispose();
    bus.dispose();
  });

  MemberDirectory build(_FakeService service) =>
      directory = MemberDirectory(service: service, bus: bus);

  test('loads once and exposes the members', () async {
    final service = _FakeService(() async => [_member('1')]);
    build(service);

    await directory.ensureLoaded();
    expect(directory.hasLoaded, isTrue);
    expect(directory.error, isNull);
    expect(directory.members.map((m) => m.id), ['1']);

    await directory.ensureLoaded(); // already loaded: no second request
    expect(service.calls, 1);
  });

  test('a failed first load reports an error and a retry recovers', () async {
    var fail = true;
    final service = _FakeService(() async {
      if (fail) throw Exception('offline');
      return [_member('1')];
    });
    build(service);

    await directory.refresh(); // never throws
    expect(directory.hasLoaded, isFalse);
    expect(directory.error, isNotNull);

    fail = false;
    await directory.refresh();
    expect(directory.hasLoaded, isTrue);
    expect(directory.error, isNull);
    expect(directory.members, hasLength(1));
  });

  test('a failed refresh keeps the data already loaded', () async {
    var fail = false;
    final service = _FakeService(() async {
      if (fail) throw Exception('server down');
      return [_member('1')];
    });
    build(service);
    await directory.refresh();

    fail = true;
    await directory.refresh();
    expect(directory.hasLoaded, isTrue);
    expect(directory.members, hasLength(1)); // still shown
    expect(directory.error, isNotNull); // and flagged as stale
  });

  test('overlapping refreshes share one request, then exactly one follow-up', () async {
    final completers = [
      Completer<List<Member>>(),
      Completer<List<Member>>(),
      Completer<List<Member>>(),
    ];
    var requested = 0;
    final service = _FakeService(() => completers[requested++].future);
    build(service);

    final first = directory.refresh();
    directory.refresh();
    directory.refresh();
    expect(service.calls, 1);

    completers[0].complete([_member('1')]);
    await first;
    // The change that triggered the extra refresh requests may have landed
    // after the first read, so exactly one more load starts.
    expect(service.calls, 2);

    completers[1].complete([_member('1'), _member('2')]);
    await pumpEventQueue();
    expect(directory.members, hasLength(2));
    expect(service.calls, 2);
  });

  test('a data-bus bump refreshes once data has been requested', () async {
    final service = _FakeService(() async => [_member('1')]);
    build(service);
    await directory.ensureLoaded();
    expect(service.calls, 1);

    bus.bump();
    await pumpEventQueue();
    expect(service.calls, 2);
  });

  test('a bump before the first load does not fetch', () async {
    final service = _FakeService(() async => [_member('1')]);
    build(service);

    bus.bump();
    await pumpEventQueue();
    expect(service.calls, 0);
  });

  test('disposing while a load is running is safe', () async {
    final completer = Completer<List<Member>>();
    final service = _FakeService(() => completer.future);
    build(service);

    final pending = directory.refresh();
    directory.dispose();
    completer.complete([_member('1')]);
    await pending; // must neither throw nor notify a disposed notifier

    // tearDown disposes again via a fresh instance.
    directory = MemberDirectory(service: _FakeService(() async => []), bus: bus);
  });
}
