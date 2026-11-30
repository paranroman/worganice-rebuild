import 'dart:convert';
import '../lib/domain.dart';

void main() {
  final data = demoData();
  print(jsonEncode({
    'data': data,
    'views': {'c1': projection(data, 'c1'), 'c2': projection(data, 'c2')},
  }));
}
