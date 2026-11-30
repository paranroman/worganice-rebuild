import 'dart:convert';
import 'dart:io';
import 'package:worganice_rebuild/domain.dart';

void main() {
  final data = demoData();
  stdout.writeln(
    jsonEncode({
      'data': data,
      'views': {'c1': projection(data, 'c1'), 'c2': projection(data, 'c2')},
    }),
  );
}
