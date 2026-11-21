class HouseFilters {
  final String? category;
  final double? minPrice;
  final double? maxPrice;
  final bool? hasGas;
  final bool? hasWater;
  final bool? hasElectricity;
  final bool? isAvailable;

  const HouseFilters({
    this.category,
    this.minPrice,
    this.maxPrice,
    this.hasGas,
    this.hasWater,
    this.hasElectricity,
    this.isAvailable,
  });

  HouseFilters copyWith({
    String? category,
    double? minPrice,
    double? maxPrice,
    bool? hasGas,
    bool? hasWater,
    bool? hasElectricity,
    bool? isAvailable,
  }) {
    return HouseFilters(
      category: category ?? this.category,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      hasGas: hasGas ?? this.hasGas,
      hasWater: hasWater ?? this.hasWater,
      hasElectricity: hasElectricity ?? this.hasElectricity,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  bool get isEmpty =>
      category == null &&
      minPrice == null &&
      maxPrice == null &&
      hasGas == null &&
      hasWater == null &&
      hasElectricity == null &&
      isAvailable == null;
}