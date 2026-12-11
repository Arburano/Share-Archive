import 'package:flutter_test/flutter_test.dart';
import 'package:share_archive/features/search/local_search.dart';
import 'package:share_archive/vault/item.dart';

ItemEntry entry(String id, String text, {String? note}) => ItemEntry(
  Item({
    'id': id,
    'createdAt': '2026-12-06T10:00:00Z',
    'kind': 'text',
    'userNote': ?note,
  }, dirPath: '/tmp/$id'),
  text,
);

void main() {
  final entries = [
    entry('a', 'Blind auction round: players bid without seeing the lot.'),
    entry('b', 'Recipe for borscht.\n\nBeets, cabbage, potatoes.'),
    entry('c', 'Аукціон наосліп для шоу контейнерів', note: 'ідея раунду'),
  ];

  test('find requires every word, case-insensitive', () {
    expect(findItems(entries, 'BLIND bid').map((e) => e.item.id), ['a']);
    expect(findItems(entries, 'аукціон').map((e) => e.item.id), ['c']);
    expect(findItems(entries, 'раунду').map((e) => e.item.id), ['c']);
    expect(findItems(entries, '  '), isEmpty);
  });

  test('ask ranks passages by rare matching words, one per item', () {
    final passages = passagesFor(entries, 'What did I save about beets?');
    expect(passages.map((p) => p.entry.item.id), ['b']);
    expect(passages.single.text, 'Beets, cabbage, potatoes.');

    final withNext = passagesFor(entries, 'recipe borscht');
    expect(withNext.single.text, contains('Beets'));

    final uk = passagesFor(entries, 'що я зберіг про аукціон для шоу?');
    expect(uk.first.entry.item.id, 'c');
  });

  test('ask ignores questions made only of stop words', () {
    expect(passagesFor(entries, 'what is it?'), isEmpty);
  });
}
