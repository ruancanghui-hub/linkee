import 'package:hive/hive.dart';
import '../../../domain/models/chain_color.dart';
import '../hive_constants.dart';

/// ChainColor 枚举的 Hive Adapter
class ChainColorAdapter extends TypeAdapter<ChainColor> {
  @override
  final int typeId = HiveTypeIds.chainColor;

  @override
  ChainColor read(BinaryReader reader) {
    return ChainColor.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, ChainColor obj) {
    writer.writeByte(obj.index);
  }
}
