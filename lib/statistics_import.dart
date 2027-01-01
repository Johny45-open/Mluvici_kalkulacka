part of 'main.dart';

class StatisticsMergeResult {
  final List<StatisticsSet> sets;
  final List<StatisticsFolder> folders;
  final int currentIndex;
  final int addedSets;
  final int addedFolders;

  const StatisticsMergeResult({
    required this.sets,
    required this.folders,
    required this.currentIndex,
    required this.addedSets,
    required this.addedFolders,
  });
}

StatisticsMergeResult mergeImportedStatistics({
  required List<StatisticsSet> existingSets,
  required List<StatisticsFolder> existingFolders,
  required int existingCurrentIndex,
  required Map<String, dynamic> incoming,
}) {
  validateDirectStatisticsShape(incoming);

  final sets = existingSets
      .map(
        (set) => StatisticsSet.fromJson(jsonDecode(jsonEncode(set.toJson()))),
      )
      .toList();
  final folders = existingFolders
      .map(
        (folder) =>
            StatisticsFolder.fromJson(jsonDecode(jsonEncode(folder.toJson()))),
      )
      .toList();

  final incomingFolders = (incoming['folders'] as List)
      .map(
        (raw) =>
            StatisticsFolder.fromJson(Map<String, dynamic>.from(raw as Map)),
      )
      .toList();
  final incomingSets = (incoming['sets'] as List)
      .map(
        (raw) => StatisticsSet.fromJson(Map<String, dynamic>.from(raw as Map)),
      )
      .toList();

  final folderIds = {for (final folder in folders) folder.id};
  final folderNames = {
    for (final folder in folders) normalizeDirectImportName(folder.name),
  };
  final folderIdRemap = <String, String>{};
  var addedFolders = 0;

  for (final folder in incomingFolders) {
    final originalId = folder.id;
    final normalizedName = normalizeDirectImportName(folder.name);
    if (folderIds.contains(folder.id)) {
      final collision = folders.firstWhere((item) => item.id == folder.id);
      if (normalizeDirectImportName(collision.name) == normalizedName) {
        folderIdRemap[originalId] = folder.id;
        continue;
      }
      final replacementId = _generateLocalDirectImportId();
      folderIdRemap[originalId] = replacementId;
      folder.id = replacementId;
    } else if (folderNames.contains(normalizedName)) {
      folderIdRemap[originalId] = _generateLocalDirectImportId();
      folder.id = folderIdRemap[originalId]!;
    }
    folders.add(folder);
    folderIds.add(folder.id);
    folderNames.add(normalizedName);
    addedFolders++;
  }

  final setIds = {for (final set in sets) set.id};
  final setNames = {
    for (final set in sets) normalizeDirectImportName(set.name),
  };
  var addedSets = 0;
  for (final set in incomingSets) {
    if (set.folderId != null) {
      set.folderId = folderIdRemap[set.folderId] ?? set.folderId;
    }
    if (setIds.contains(set.id)) {
      set.id = _generateLocalDirectImportId();
    }
    final baseName = set.name;
    var normalizedName = normalizeDirectImportName(set.name);
    var suffix = 2;
    while (setNames.contains(normalizedName)) {
      set.name = '$baseName ($suffix)';
      normalizedName = normalizeDirectImportName(set.name);
      suffix++;
    }
    sets.add(set);
    setIds.add(set.id);
    setNames.add(normalizedName);
    addedSets++;
  }

  final currentIndex = existingSets.isEmpty
      ? (sets.isEmpty ? 0 : existingCurrentIndex.clamp(0, sets.length - 1))
      : existingCurrentIndex.clamp(0, sets.length - 1);
  return StatisticsMergeResult(
    sets: sets,
    folders: folders,
    currentIndex: currentIndex,
    addedSets: addedSets,
    addedFolders: addedFolders,
  );
}

String _generateLocalDirectImportId() =>
    'direct_${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(1 << 32)}';
