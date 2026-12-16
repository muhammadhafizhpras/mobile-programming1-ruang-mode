/// Helper konversi JSON yang toleran terhadap null / tipe angka berbeda.
double toDouble(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

int toInt(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

String? toStr(dynamic v) => v?.toString();

List<String> toStrList(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : const [];
