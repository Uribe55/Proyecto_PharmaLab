/// IDs internos independientes del código comercial del producto o lote.
String inventoryId(String prefix, int number) {
  if (!['PROD', 'CAT', 'LOTE'].contains(prefix) ||
      number < 0 ||
      number > 999999999) {
    throw ArgumentError('Contador de inventario inválido.');
  }
  return prefix + number.toString().padLeft(3, '0');
}

String normalizeInventoryName(String value) {
  var result = value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  const accents = 'áéíóúü';
  const plain = 'aeiouu';
  for (var i = 0; i < accents.length; i++) {
    result = result.replaceAll(accents[i], plain[i]);
  }
  return result;
}
