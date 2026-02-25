// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messege_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class MessageModelAdapter extends TypeAdapter<MessageModel> {
  @override
  final int typeId = 2;

  @override
  MessageModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MessageModel(
      id: fields[0] as String,
      senderId: fields[1] as String,
      text: fields[2] as String,
      timestamp: fields[3] as DateTime,
      type: fields[4] as String,
      mediaUrl: fields[5] as String?,
      thumbnailUrl: fields[6] as String?,
      isRead: fields[7] as bool,
      status: fields[8] as MessageStatus,
      deletedBy: (fields[9] as List).cast<String>(),
      deliveredTo: (fields[10] as List).cast<String>(),
      readBy: (fields[11] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, MessageModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.senderId)
      ..writeByte(2)
      ..write(obj.text)
      ..writeByte(3)
      ..write(obj.timestamp)
      ..writeByte(4)
      ..write(obj.type)
      ..writeByte(5)
      ..write(obj.mediaUrl)
      ..writeByte(6)
      ..write(obj.thumbnailUrl)
      ..writeByte(7)
      ..write(obj.isRead)
      ..writeByte(8)
      ..write(obj.status)
      ..writeByte(9)
      ..write(obj.deletedBy)
      ..writeByte(10)
      ..write(obj.deliveredTo)
      ..writeByte(11)
      ..write(obj.readBy);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
