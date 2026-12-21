import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum CookingUnitKind { volume, weight }

class CookingUnit {
  const CookingUnit(
    this.id,
    this.name,
    this.symbol,
    this.kind,
    this.toBaseFactor,
  );

  final String id;
  final String name;
  final String symbol;
  final CookingUnitKind kind;

  /// Milliliters for volume units, grams for weight units.
  final double toBaseFactor;

  String get label => '$name ($symbol)';
}

class CookingIngredient {
  const CookingIngredient(this.id, this.name, this.gramsPerMl);

  final String id;
  final String name;
  final double gramsPerMl;

  String get label => name;
}

const cookingUnits = <CookingUnit>[
  CookingUnit('ml', 'Milliliter', 'mL', CookingUnitKind.volume, 1),
  CookingUnit('l', 'Liter', 'L', CookingUnitKind.volume, 1000),
  CookingUnit('tsp', 'Teaspoon', 'tsp', CookingUnitKind.volume, 4.92892159375),
  CookingUnit(
    'tbsp',
    'Tablespoon',
    'tbsp',
    CookingUnitKind.volume,
    14.78676478125,
  ),
  CookingUnit('cup', 'Cup', 'cup', CookingUnitKind.volume, 236.5882365),
  CookingUnit(
    'fl-oz',
    'Fluid ounce',
    'fl oz',
    CookingUnitKind.volume,
    29.5735295625,
  ),
  CookingUnit('pt', 'Pint', 'pt', CookingUnitKind.volume, 473.176473),
  CookingUnit('qt', 'Quart', 'qt', CookingUnitKind.volume, 946.352946),
  CookingUnit('gal', 'Gallon', 'gal', CookingUnitKind.volume, 3785.411784),
  CookingUnit('g', 'Gram', 'g', CookingUnitKind.weight, 1),
  CookingUnit('kg', 'Kilogram', 'kg', CookingUnitKind.weight, 1000),
  CookingUnit('mg', 'Milligram', 'mg', CookingUnitKind.weight, 0.001),
  CookingUnit('oz', 'Ounce', 'oz', CookingUnitKind.weight, 28.349523125),
  CookingUnit('lb', 'Pound', 'lb', CookingUnitKind.weight, 453.59237),
];

const cookingIngredients = <CookingIngredient>[
  CookingIngredient('water', 'Water', 1.0),
  CookingIngredient('milk', 'Milk', 1.03),
  CookingIngredient('flour', 'All-purpose flour', 0.53),
  CookingIngredient('granulated-sugar', 'Granulated sugar', 0.85),
  CookingIngredient('brown-sugar', 'Brown sugar', 0.72),
  CookingIngredient('butter', 'Butter', 0.955),
  CookingIngredient('honey', 'Honey', 1.42),
  CookingIngredient('rice', 'Rice', 0.85),
  CookingIngredient('oats', 'Rolled oats', 0.38),
  CookingIngredient('salt', 'Salt', 1.2),
  CookingIngredient('cocoa', 'Cocoa powder', 0.52),
  CookingIngredient('olive-oil', 'Olive oil', 0.92),
];

CookingUnit _findCookingUnit(String id) {
  for (final unit in cookingUnits) {
    if (unit.id == id) return unit;
  }
  throw ArgumentError('Unknown cooking unit "$id".');
}

CookingIngredient _findCookingIngredient(String id) {
  for (final ingredient in cookingIngredients) {
    if (ingredient.id == id) return ingredient;
  }
  throw ArgumentError('Unknown ingredient "$id".');
}

/// Converts between cooking volume and weight units using ingredient density.
double convertCookingAmount({
  required double value,
  required String fromUnitId,
  required String toUnitId,
  required String ingredientId,
}) {
  if (!value.isFinite) {
    throw ArgumentError('Value must be a finite number.');
  }
  final from = _findCookingUnit(fromUnitId);
  final to = _findCookingUnit(toUnitId);
  final ingredient = _findCookingIngredient(ingredientId);
  if (from.kind == to.kind) {
    return value * from.toBaseFactor / to.toBaseFactor;
  }
  if (from.kind == CookingUnitKind.volume) {
    final milliliters = value * from.toBaseFactor;
    final grams = milliliters * ingredient.gramsPerMl;
    return grams / to.toBaseFactor;
  }
  final grams = value * from.toBaseFactor;
  final milliliters = grams / ingredient.gramsPerMl;
  return milliliters / to.toBaseFactor;
}

String formatCookingAmount(double value) {
  if (!value.isFinite) return '';
  if (value.abs() < 1e-9) return '0';
  var text = value.toStringAsFixed(4);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text == '-0' ? '0' : text;
}

class CookingConverterScreen extends StatefulWidget {
  const CookingConverterScreen({super.key});

  @override
  State<CookingConverterScreen> createState() => _CookingConverterScreenState();
}

class _CookingConverterScreenState extends State<CookingConverterScreen> {
  final _amountController = TextEditingController(text: '1');
  String _ingredientId = 'flour';
  String _fromUnitId = 'cup';
  String _toUnitId = 'g';

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _swapUnits() {
    setState(() {
      final previous = _fromUnitId;
      _fromUnitId = _toUnitId;
      _toUnitId = previous;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = double.tryParse(_amountController.text.trim());
    double? converted;
    var error = '';
    if (amount == null) {
      error = 'Enter a valid numeric amount.';
    } else {
      try {
        converted = convertCookingAmount(
          value: amount,
          fromUnitId: _fromUnitId,
          toUnitId: _toUnitId,
          ingredientId: _ingredientId,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final fromUnit = _findCookingUnit(_fromUnitId);
    final toUnit = _findCookingUnit(_toUnitId);
    final ingredient = _findCookingIngredient(_ingredientId);
    return Scaffold(
      appBar: AppBar(title: const Text('Cooking Measurement Converter')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Convert recipe volumes and weights using ingredient '
                  'densities. Supports cups, spoons, liters, grams, ounces, '
                  'pounds, and more.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _ingredientId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Ingredient',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final ingredient in cookingIngredients)
                      DropdownMenuItem(
                        value: ingredient.id,
                        child: Text(ingredient.label),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _ingredientId = value ?? 'flour'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _fromUnitId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'From unit',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final unit in cookingUnits)
                            DropdownMenuItem(
                              value: unit.id,
                              child: Text(unit.label),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _fromUnitId = value ?? 'cup'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Swap units',
                      onPressed: _swapUnits,
                      icon: const Icon(Icons.swap_horiz),
                    ),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _toUnitId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'To unit',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final unit in cookingUnits)
                            DropdownMenuItem(
                              value: unit.id,
                              child: Text(unit.label),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _toUnitId = value ?? 'g'),
                      ),
                    ),
                  ],
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (converted != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Converted amount',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${formatCookingAmount(amount!)} '
                            '${fromUnit.symbol} = '
                            '${formatCookingAmount(converted)} '
                            '${toUnit.symbol}',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ingredient: ${ingredient.name} '
                            '(${ingredient.gramsPerMl} g/mL)',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (fromUnit.kind != toUnit.kind)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Volume-to-weight conversion uses the selected '
                                'ingredient density.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              ingredient.name,
              if (converted != null)
                '${formatCookingAmount(converted)} ${toUnit.symbol}'
              else
                'Invalid amount',
            ],
          ),
        ],
      ),
    );
  }
}
