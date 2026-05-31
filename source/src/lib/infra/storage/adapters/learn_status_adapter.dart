import 'package:hive/hive.dart';
import '../../../domain/models/learn_status.dart';
import '../hive_constants.dart';

/// LearnStatus 枚举的 Hive Adapter
class LearnStatusAdapter extends TypeAdapter<LearnStatus> {
  @override
  final int typeId = HiveTypeIds.learnStatus;

  @override
  LearnStatus read(BinaryReader reader) {
    return LearnStatus.values[reader.readByte()];
  }

  @override
  void write(BinaryWriter writer, LearnStatus obj) {
    writer.writeByte(obj.index);
  }
}
