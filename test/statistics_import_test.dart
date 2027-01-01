import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';

void main() {
  test('merge preserves existing sets and renames duplicate names', () {
    final existing = StatisticsSet(
      id: 'existing',
      name: 'Mereni',
      fieldNames: const ['Hodnota'],
      records: const [],
    );
    final incoming = <String, dynamic>{
      'schemaVersion': 1,
      'folders': <dynamic>[],
      'sets': [
        {
          'id': 'incoming',
          'name': 'Měření',
          'fieldNames': ['Hodnota'],
          'fieldUnits': [null],
          'records': <dynamic>[],
          'folderId': null,
        },
      ],
      'currentIndex': 0,
    };

    final result = mergeImportedStatistics(
      existingSets: [existing],
      existingFolders: const [],
      existingCurrentIndex: 0,
      incoming: incoming,
    );

    expect(result.sets, hasLength(2));
    expect(result.sets.first.name, 'Mereni');
    expect(result.sets.last.name, 'Měření (2)');
  });

  test('merge remaps folder ids and preserves linked sets', () {
    final existing = StatisticsFolder(id: 'existing-folder', name: 'Old');
    final incoming = <String, dynamic>{
      'schemaVersion': 1,
      'folders': [
        {'id': 'incoming-folder', 'name': 'New'},
      ],
      'sets': [
        {
          'id': 'incoming-set',
          'name': 'Set',
          'fieldNames': ['Hodnota'],
          'fieldUnits': [null],
          'records': <dynamic>[],
          'folderId': 'incoming-folder',
        },
      ],
      'currentIndex': 0,
    };

    final result = mergeImportedStatistics(
      existingSets: const [],
      existingFolders: [existing],
      existingCurrentIndex: 0,
      incoming: incoming,
    );

    expect(result.folders, hasLength(2));
    expect(result.sets.single.folderId, result.folders.last.id);
  });
}
