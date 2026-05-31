import 'package:hive/hive.dart';
import '../../../domain/models/platform.dart';
import '../hive_constants.dart';

/// Platform 枚举的 Hive Adapter
class PlatformAdapter extends TypeAdapter<Platform> {
  @override
  final int typeId = HiveTypeIds.platform;

  @override
  Platform read(BinaryReader reader) {
    return Platform.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, Platform obj) {
    writer.writeByte(obj.index);
  }
}
