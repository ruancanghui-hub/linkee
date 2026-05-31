import 'package:hive/hive.dart';
import '../../../domain/models/chain_node.dart';
import '../hive_constants.dart';

/// ChainNode 实体的 Hive Adapter
class ChainNodeAdapter extends TypeAdapter<ChainNode> {
  @override
  final int typeId = HiveTypeIds.chainNode;

  @override
  ChainNode read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ChainNode(
      id: fields[0] as String,
      chainId: fields[1] as String,
      fragmentId: fields[2] as String,
      order: fields[3] as int,
      nodeNote: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ChainNode obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.chainId)
      ..writeByte(2)
      ..write(obj.fragmentId)
      ..writeByte(3)
      ..write(obj.order)
      ..writeByte(4)
      ..write(obj.nodeNote);
  }
}
