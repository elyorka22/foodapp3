/// Price suffix for a product card. Piece sales stay unlabeled.
String? saleUnitSuffix(String? saleUnit, int? saleGrams) {
  if (saleUnit == null || saleUnit.isEmpty || saleUnit == 'dona') return null;
  if (saleUnit == 'gr' && saleGrams != null && saleGrams > 0) {
    return '$saleGrams gr';
  }
  return saleUnit;
}
