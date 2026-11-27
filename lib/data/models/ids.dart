String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

int _counter = 0;
