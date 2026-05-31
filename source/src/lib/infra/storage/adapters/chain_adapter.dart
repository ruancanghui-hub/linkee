import 'package:hive/hive.dart';
import '../../../domain/models/chain.dart';
import '../hive_constants.dart';

/// Chain 实体的 Hive Adapter
class ChainAdapter extends TypeAdapter<Chain> {
  @override
  final int typeId = HiveTypeIds.chain;

  @override
  Chain read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Chain(
      id: fields[0] as String,
      title: fields[1] as String,
      description: fields[2] as String?,
      coverColor: fields[3] as dynamic, // ChainColor enum
      isPublic: fields[4] as bool,
      shareToken: fields[5] as String?,
      createdAt: fields[6] as DateTime,
      updatedAt: fields[7] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, Chain obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.coverColor)
      ..writeByte(4)
      ..write(obj.isPublic)
      ..writeByte(5)
      ..write(obj.shareToken)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt);
  }
}
