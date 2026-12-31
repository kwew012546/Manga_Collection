class Volume {
  int number;
  bool isOwned;

  Volume({required this.number, this.isOwned = false});

  Map<String, dynamic> toJson() => {
        'number': number,
        'isOwned': isOwned,
      };

  factory Volume.fromJson(Map<String, dynamic> json) {
    final rawNum = json['number'];
    final parsedNum = rawNum is int ? rawNum : int.tryParse('$rawNum') ?? 1;
    return Volume(
      number: parsedNum,
      isOwned: json['isOwned'] == true,
    );
  }
}

class Comic {
  static const int maxVolumes = 1000;

  String id;
  String title;
  String note;
  String coverPath;
  List<Volume> volumes;

  Comic({
    required this.id,
    required this.title,
    this.note = "",
    this.coverPath = "",
    required this.volumes,
  });

  // Helper factory for creating new comics with generated volumes
  factory Comic.create({
    required String id,
    required String title,
    String note = "",
    String coverPath = "",
    int totalVol = 0,
  }) {
    final safeTotal = totalVol.clamp(0, maxVolumes);
    return Comic(
      id: id,
      title: title,
      note: note,
      coverPath: coverPath,
      volumes: List.generate(safeTotal, (i) => Volume(number: i + 1, isOwned: true)),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'coverPath': coverPath,
        'volumes': volumes.map((v) => v.toJson()).toList(),
      };

  factory Comic.fromJson(Map<String, dynamic> json) {
    final volData = json['volumes'];
    final parsedVolumes = <Volume>[];
    if (volData is List) {
      for (final item in volData) {
        if (item is Map) {
          parsedVolumes.add(Volume.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawId = json['id']?.toString().trim() ?? '';
    final rawTitle = json['title']?.toString() ?? '';

    return Comic(
      id: rawId.isNotEmpty ? rawId : DateTime.now().microsecondsSinceEpoch.toString(),
      title: rawTitle.isNotEmpty ? rawTitle : 'ไม่มีชื่อเรื่อง',
      note: json['note']?.toString() ?? '',
      coverPath: json['coverPath']?.toString() ?? '',
      volumes: parsedVolumes,
    );
  }
}
