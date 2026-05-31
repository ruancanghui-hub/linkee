import 'package:hive/hive.dart';
import '../../../domain/models/study_session.dart';
import '../hive_constants.dart';

/// StudySession 实体的 Hive Adapter
class StudySessionAdapter extends TypeAdapter<StudySession> {
  @override
  final int typeId = HiveTypeIds.studySession;

  @override
  StudySession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StudySession(
      id: fields[0] as String,
      chainId: fields[1] as String?,
      fragmentId: fields[2] as String,
      nodeId: fields[3] as String?,
      note: fields[4] as String?,
      duration: fields[5] as int?,
      createdAt: fields[6] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, StudySession obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.chainId)
      ..writeByte(2)
      ..write(obj.fragmentId)
      ..writeByte(3)
      ..write(obj.nodeId)
      ..writeByte(4)
      ..write(obj.note)
      ..writeByte(5)
      ..write(obj.duration)
      ..writeByte(6)
      ..write(obj.createdAt);
  }
}
