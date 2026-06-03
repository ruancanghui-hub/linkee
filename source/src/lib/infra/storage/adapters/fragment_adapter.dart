import 'package:hive/hive.dart';
import '../../../domain/models/fragment.dart';
import '../hive_constants.dart';

/// Fragment 实体的 Hive Adapter
class FragmentAdapter extends TypeAdapter<Fragment> {
  @override
  final int typeId = HiveTypeIds.fragment;

  @override
  Fragment read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Fragment(
      id: fields[0] as String,
      url: fields[1] as String,
      title: fields[2] as String,
      description: fields[3] as String?,
      coverUrl: fields[4] as String?,
      localCoverPath: fields[12] as String?,
      platform: fields[5] as dynamic, // Platform enum
      tags: (fields[6] as List).cast<String>(),
      note: fields[7] as String?,
      learnStatus: fields[8] as dynamic, // LearnStatus enum
      openCount: fields[9] as int,
      createdAt: fields[10] as DateTime,
      updatedAt: fields[11] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, Fragment obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.url)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.coverUrl)
      ..writeByte(5)
      ..write(obj.platform)
      ..writeByte(6)
      ..write(obj.tags)
      ..writeByte(7)
      ..write(obj.note)
      ..writeByte(8)
      ..write(obj.learnStatus)
      ..writeByte(9)
      ..write(obj.openCount)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.updatedAt)
      ..writeByte(12)
      ..write(obj.localCoverPath);
  }
}
