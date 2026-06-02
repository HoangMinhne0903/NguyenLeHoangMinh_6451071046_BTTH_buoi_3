import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class DetailSectionData {
  const DetailSectionData({
    required this.title,
    required this.subtitle,
    required this.meta,
  });

  final String title;
  final String subtitle;
  final String meta;

  DetailSectionData copyWith({String? title, String? subtitle, String? meta}) {
    return DetailSectionData(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      meta: meta ?? this.meta,
    );
  }

  Map<String, dynamic> toJson() {
    return {'title': title, 'subtitle': subtitle, 'meta': meta};
  }

  factory DetailSectionData.fromJson(Map<String, dynamic> json) {
    return DetailSectionData(
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      meta: (json['meta'] ?? '').toString(),
    );
  }
}

class ResumeFileData {
  const ResumeFileData({
    required this.fileName,
    required this.filePath,
    required this.sizeBytes,
    required this.addedAtIso,
  });

  final String fileName;
  final String filePath;
  final int sizeBytes;
  final String addedAtIso;

  ResumeFileData copyWith({
    String? fileName,
    String? filePath,
    int? sizeBytes,
    String? addedAtIso,
  }) {
    return ResumeFileData(
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      addedAtIso: addedAtIso ?? this.addedAtIso,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'file_name': fileName,
      'file_path': filePath,
      'size_bytes': sizeBytes,
      'added_at_iso': addedAtIso,
    };
  }

  factory ResumeFileData.fromJson(Map<String, dynamic> json) {
    return ResumeFileData(
      fileName: (json['file_name'] ?? '').toString(),
      filePath: (json['file_path'] ?? '').toString(),
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      addedAtIso: (json['added_at_iso'] ?? '').toString(),
    );
  }
}

class ProfileData {
  const ProfileData({
    required this.aboutMe,
    required this.work,
    required this.education,
    required this.appreciations,
    required this.skills,
    required this.languages,
    required this.resumes,
  });

  final String aboutMe;
  final DetailSectionData work;
  final DetailSectionData education;
  final List<DetailSectionData> appreciations;
  final List<String> skills;
  final List<String> languages;
  final List<ResumeFileData> resumes;

  factory ProfileData.defaults() {
    return ProfileData(
      aboutMe:
          'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Lectus id commodo egestas metus interdum dolor.',
      work: const DetailSectionData(
        title: 'Manager',
        subtitle: 'Amazon Inc',
        meta: 'Jan 2015 - Feb 2022 - 5 Years',
      ),
      education: const DetailSectionData(
        title: 'Information Technology',
        subtitle: 'University of Oxford',
        meta: 'Sep 2010 - Aug 2013 - 5 Years',
      ),
      appreciations: const [
        DetailSectionData(
          title: 'Wireless Symposium (RWS)',
          subtitle: 'Young Scientist',
          meta: '2014',
        ),
      ],
      skills: const [
        'Leadership',
        'Teamwork',
        'Visioner',
        'Target oriented',
        'Consistent',
      ],
      languages: const ['English', 'German', 'Spanish', 'Mandarin', 'Italy'],
      resumes: const [
        ResumeFileData(
          fileName: 'Jannet kusia - CV - UI/UX Designer.pdf',
          filePath: '',
          sizeBytes: 867 * 1024,
          addedAtIso: '2022-02-14T07:30:00.000',
        ),
      ],
    );
  }

  ProfileData copyWith({
    String? aboutMe,
    DetailSectionData? work,
    DetailSectionData? education,
    List<DetailSectionData>? appreciations,
    List<String>? skills,
    List<String>? languages,
    List<ResumeFileData>? resumes,
  }) {
    return ProfileData(
      aboutMe: aboutMe ?? this.aboutMe,
      work: work ?? this.work,
      education: education ?? this.education,
      appreciations: appreciations ?? this.appreciations,
      skills: skills ?? this.skills,
      languages: languages ?? this.languages,
      resumes: resumes ?? this.resumes,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': 1,
      'about_me': aboutMe,
      'work_title': work.title,
      'work_subtitle': work.subtitle,
      'work_meta': work.meta,
      'education_title': education.title,
      'education_subtitle': education.subtitle,
      'education_meta': education.meta,
      'appreciations_json': jsonEncode(
        appreciations.map((item) => item.toJson()).toList(),
      ),
      'skills_json': jsonEncode(skills),
      'languages_json': jsonEncode(languages),
      'resumes_json': jsonEncode(resumes.map((item) => item.toJson()).toList()),
    };
  }

  factory ProfileData.fromDbMap(Map<String, Object?> map) {
    final defaults = ProfileData.defaults();

    List<String> decodeTags(String key, List<String> fallback) {
      final raw = map[key];
      if (raw is! String || raw.isEmpty) {
        return fallback;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return fallback;
      }

      return decoded.map((item) => item.toString()).toList();
    }

    List<DetailSectionData> decodeDetailList({
      required String key,
      required List<DetailSectionData> fallback,
      String? legacyTitleKey,
      String? legacySubtitleKey,
      String? legacyMetaKey,
    }) {
      final raw = map[key];
      if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map(
                (item) => DetailSectionData.fromJson(
                  item.map(
                    (innerKey, value) => MapEntry(innerKey.toString(), value),
                  ),
                ),
              )
              .toList();
        }
      }

      if (legacyTitleKey != null &&
          legacySubtitleKey != null &&
          legacyMetaKey != null &&
          map[legacyTitleKey] != null) {
        return [
          DetailSectionData(
            title: (map[legacyTitleKey] ?? '').toString(),
            subtitle: (map[legacySubtitleKey] ?? '').toString(),
            meta: (map[legacyMetaKey] ?? '').toString(),
          ),
        ];
      }

      return fallback;
    }

    List<ResumeFileData> decodeResumeList(List<ResumeFileData> fallback) {
      final raw = map['resumes_json'];
      if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map(
                (item) => ResumeFileData.fromJson(
                  item.map(
                    (innerKey, value) => MapEntry(innerKey.toString(), value),
                  ),
                ),
              )
              .toList();
        }
      }

      final legacyName = map['resume_name'];
      final legacyMeta = map['resume_meta'];
      if (legacyName != null && legacyMeta != null) {
        return [
          ResumeFileData(
            fileName: legacyName.toString(),
            filePath: '',
            sizeBytes: 0,
            addedAtIso: legacyMeta.toString(),
          ),
        ];
      }

      return fallback;
    }

    return ProfileData(
      aboutMe: (map['about_me'] as String?) ?? defaults.aboutMe,
      work: DetailSectionData(
        title: (map['work_title'] as String?) ?? defaults.work.title,
        subtitle: (map['work_subtitle'] as String?) ?? defaults.work.subtitle,
        meta: (map['work_meta'] as String?) ?? defaults.work.meta,
      ),
      education: DetailSectionData(
        title: (map['education_title'] as String?) ?? defaults.education.title,
        subtitle:
            (map['education_subtitle'] as String?) ??
            defaults.education.subtitle,
        meta: (map['education_meta'] as String?) ?? defaults.education.meta,
      ),
      appreciations: decodeDetailList(
        key: 'appreciations_json',
        fallback: defaults.appreciations,
        legacyTitleKey: 'appreciation_title',
        legacySubtitleKey: 'appreciation_subtitle',
        legacyMetaKey: 'appreciation_meta',
      ),
      skills: decodeTags('skills_json', defaults.skills),
      languages: decodeTags('languages_json', defaults.languages),
      resumes: decodeResumeList(defaults.resumes),
    );
  }
}

abstract class ProfileStore {
  Future<ProfileData> loadProfile();

  Future<void> saveProfile(ProfileData data);
}

class MemoryProfileStore implements ProfileStore {
  MemoryProfileStore([ProfileData? seed])
    : _data = seed ?? ProfileData.defaults();

  ProfileData _data;

  @override
  Future<ProfileData> loadProfile() async => _data;

  @override
  Future<void> saveProfile(ProfileData data) async {
    _data = data;
  }
}

class SqliteProfileStore implements ProfileStore {
  SqliteProfileStore._();

  static final SqliteProfileStore instance = SqliteProfileStore._();

  Database? _database;

  Future<Database> get _db async {
    if (_database != null) {
      return _database!;
    }

    final dbPath = await getDatabasesPath();
    final filePath = path.join(dbPath, 'ui_profile.db');
    _database = await openDatabase(
      filePath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE profile (
            id INTEGER PRIMARY KEY,
            about_me TEXT NOT NULL,
            work_title TEXT NOT NULL,
            work_subtitle TEXT NOT NULL,
            work_meta TEXT NOT NULL,
            education_title TEXT NOT NULL,
            education_subtitle TEXT NOT NULL,
            education_meta TEXT NOT NULL,
            appreciation_title TEXT,
            appreciation_subtitle TEXT,
            appreciation_meta TEXT,
            appreciations_json TEXT NOT NULL,
            skills_json TEXT NOT NULL,
            languages_json TEXT NOT NULL,
            resume_name TEXT,
            resume_meta TEXT,
            resumes_json TEXT NOT NULL
          )
        ''');
        await db.insert('profile', ProfileData.defaults().toDbMap());
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE profile ADD COLUMN appreciations_json TEXT NOT NULL DEFAULT \'[]\'',
          );
          await db.execute(
            'ALTER TABLE profile ADD COLUMN resumes_json TEXT NOT NULL DEFAULT \'[]\'',
          );

          final rows = await db.query(
            'profile',
            where: 'id = ?',
            whereArgs: [1],
          );
          if (rows.isNotEmpty) {
            final migrated = ProfileData.fromDbMap(rows.first);
            await db.update(
              'profile',
              migrated.toDbMap(),
              where: 'id = ?',
              whereArgs: [1],
            );
          }
        }
      },
    );

    return _database!;
  }

  @override
  Future<ProfileData> loadProfile() async {
    final db = await _db;
    final rows = await db.query('profile', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) {
      final defaults = ProfileData.defaults();
      await db.insert('profile', defaults.toDbMap());
      return defaults;
    }

    return ProfileData.fromDbMap(rows.first);
  }

  @override
  Future<void> saveProfile(ProfileData data) async {
    final db = await _db;
    await db.update(
      'profile',
      data.toDbMap(),
      where: 'id = ?',
      whereArgs: [1],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
