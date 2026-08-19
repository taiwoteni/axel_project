// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_thumb.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CachedThumbnailAdapter extends TypeAdapter<CachedThumbnail> {
  @override
  final int typeId = 1;

  @override
  CachedThumbnail read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedThumbnail(
      fields[0] as String,
      (fields[1] as List).cast<int>(),
    );
  }

  @override
  void write(BinaryWriter writer, CachedThumbnail obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.video_url)
      ..writeByte(1)
      ..write(obj.thumbnail_data);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedThumbnailAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
