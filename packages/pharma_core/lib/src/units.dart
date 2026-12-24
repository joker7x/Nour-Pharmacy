/// What the cashier is counting: a full pack (علبة) or a single strip (شريط).
enum SaleUnit { pack, strip }

extension SaleUnitLabels on SaleUnit {
  String get singular => this == SaleUnit.pack ? 'علبة' : 'شريط';
  String get plural => this == SaleUnit.pack ? 'علب' : 'شرائط';
}
