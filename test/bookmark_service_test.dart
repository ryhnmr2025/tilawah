import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilawah/services/bookmark_service.dart';

void main() {
  final service = BookmarkService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service.clear();
  });

  test('bookmark terpisah untuk tiap akun', () async {
    await service.loadFor('a@mail.com');
    await service.insert('2:255');
    await service.setLastRead('2:255');

    await service.loadFor('b@mail.com');
    expect(service.bookmarks, isEmpty);
    expect(service.lastRead, isNull);
    await service.insert('1:1');

    await service.loadFor('a@mail.com');
    expect(service.bookmarks, ['2:255']);
    expect(service.lastRead, '2:255');
  });

  test('data versi lama dipindah ke akun pertama', () async {
    SharedPreferences.setMockInitialValues({
      'bookmarks': ['1:1', '2:2'],
      'last_read': '2:2',
    });

    await service.loadFor('a@mail.com');
    expect(service.bookmarks, ['1:1', '2:2']);
    expect(service.lastRead, '2:2');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('bookmarks'), isFalse);
    expect(prefs.containsKey('last_read'), isFalse);

    await service.loadFor('b@mail.com');
    expect(service.bookmarks, isEmpty);
  });

  test('hapus lalu urungkan mengembalikan posisi semula', () async {
    await service.loadFor('a@mail.com');
    await service.insert('3:3');
    await service.insert('2:2');
    await service.insert('1:1');
    expect(service.bookmarks, ['1:1', '2:2', '3:3']);

    final index = await service.remove('2:2');
    expect(index, 1);
    expect(service.bookmarks, ['1:1', '3:3']);

    await service.insert('2:2', index);
    expect(service.bookmarks, ['1:1', '2:2', '3:3']);
    expect(await service.remove('9:9'), -1);
  });

  test('toggle dan logout', () async {
    await service.loadFor('a@mail.com');
    expect(await service.toggle('5:5'), isTrue);
    expect(service.isBookmarked('5:5'), isTrue);
    expect(await service.toggle('5:5'), isFalse);
    expect(service.isBookmarked('5:5'), isFalse);

    await service.insert('6:6');
    service.clear();
    expect(service.bookmarks, isEmpty);

    // tersimpan di perangkat, muncul lagi saat login
    await service.loadFor('a@mail.com');
    expect(service.bookmarks, ['6:6']);
  });
}
