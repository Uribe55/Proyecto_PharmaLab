import 'package:flutter/material.dart';

import 'admin_catalog_maintenance_screen.dart';

import '../../models/dashboard_models.dart';
import '../../models/product.dart';
import '../../services/pharma_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/admin_inventory_viewmodel.dart';
import '../../widgets/app_header.dart';
import '../../widgets/admin_scroll_layout.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/dashboard/dashboard_alerts.dart';
import '../../widgets/dashboard/dashboard_charts.dart';
import '../../widgets/dashboard/dashboard_kpi_card.dart';
import '../../widgets/empty_state.dart';

enum InventoryFilter { todos, agotados, bajo, vencidos, porVencer }

/// Detalle de inventario, stock utilizable y vencimientos.
///
/// El stock se toma de `lotes_productos` cuando hay
/// Firestore; en modo local se muestra el stock del catálogo de demostración y
/// se indica que no hay lotes ni vencimientos disponibles.
class AdminInventoryScreen extends StatefulWidget {
  const AdminInventoryScreen({
    super.key,
    required this.viewModel,
    this.initialFilter = InventoryFilter.todos,
  });

  final AdminDashboardViewModel viewModel;
  final InventoryFilter initialFilter;

  @override
  State<AdminInventoryScreen> createState() => _AdminInventoryScreenState();
}

class _AdminInventoryScreenState extends State<AdminInventoryScreen> {
  late InventoryFilter _filter = widget.initialFilter;
  late final AdminInventoryViewModel _actions = AdminInventoryViewModel(
    onChanged: widget.viewModel.loadInventory,
  );

  @override
  void dispose() {
    _actions.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // El resultado de pop llega antes de terminar la animación. Esperar a que
  // la ruta desaparezca evita liberar controladores aún usados por el diálogo.
  Future<T?> _inventoryDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) async {
    final route = DialogRoute<T>(context: context, builder: builder);
    final result = await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
    return result;
  }

  Future<void> _showCreateProduct() async {
    Map<String, String> categories;
    try {
      categories = await _actions.loadCategories();
    } catch (_) {
      _showMessage('No se pudieron cargar las categorías. Revisa la conexión.');
      return;
    }
    if (!mounted) return;
    if (PharmaService.instance.usesFirebase && categories.isEmpty) {
      _showMessage('Registra una categoría antes de crear productos.');
      return;
    }
    String? categoryId = categories.keys.firstOrNull;
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final brand = TextEditingController();
    final presentation = TextEditingController();
    final price = TextEditingController();
    final stock = TextEditingController(text: '0');
    final unit = TextEditingController(text: 'Unidad');
    final description = TextEditingController();
    final code = TextEditingController();
    final concentration = TextEditingController();
    final material = TextEditingController();
    final size = TextEditingController();
    final units = TextEditingController(text: '1');
    final lot = TextEditingController();
    DateTime? expiresAt;
    var category = ProductCategory.reactivosQuimicaSanguinea;
    var requiresExpiry = false;

    final shouldSave = await _inventoryDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nuevo producto'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      label: 'Nombre',
                      isRequired: true,
                      hint: 'Ej. TSH ELISA',
                      controller: name,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Ingresa el nombre.'
                          : null,
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Marca',
                      hint: 'Ej. Wiener Lab',
                      controller: brand,
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Presentación',
                      isRequired: true,
                      hint: 'Ej. Kit x 96 pocillos',
                      controller: presentation,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Ingresa la presentación.'
                          : null,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 10),
                    if (categories.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                        items: [
                          for (final entry in categories.entries)
                            DropdownMenuItem(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setDialogState(() => categoryId = value),
                      )
                    else
                      DropdownButtonFormField<ProductCategory>(
                        isExpanded: true,
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                        items: [
                          for (final item in ProductCategory.values)
                            DropdownMenuItem(
                              value: item,
                              child: Text(
                                item.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() => category = value);
                        },
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Precio (Bs)',
                            isRequired: true,
                            hint: '0.00',
                            controller: price,
                            validator: (value) {
                              final amount = double.tryParse(
                                (value ?? '').replaceAll(',', '.'),
                              );
                              return amount == null ||
                                      !amount.isFinite ||
                                      amount <= 0
                                  ? 'Precio inválido.'
                                  : null;
                            },
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: 'Stock inicial',
                            isRequired: true,
                            hint: '0',
                            controller: stock,
                            validator: (value) {
                              final amount = int.tryParse(value ?? '');
                              return amount == null || amount < 0
                                  ? 'Stock inválido.'
                                  : null;
                            },
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Unidad de venta',
                      isRequired: true,
                      hint: 'Caja, kit, equipo…',
                      controller: unit,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Ingresa la unidad.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Código de producto',
                      hint: 'Ej. MED-001',
                      controller: code,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Concentración',
                      hint: 'Ej. 500 mg (si corresponde)',
                      controller: concentration,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Material',
                      hint: 'Ej. Nitrilo (si corresponde)',
                      controller: material,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Talla o tamaño',
                      hint: 'Ej. M, 10 ml (si corresponde)',
                      controller: size,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Unidades por envase',
                      isRequired: true,
                      hint: '1',
                      controller: units,
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          (int.tryParse(value ?? '') ?? 0) <= 0
                          ? 'Ingresa una cantidad mayor que cero.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Descripción',
                      hint: 'Uso y características del producto',
                      controller: description,
                      maxLines: 2,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: requiresExpiry,
                      onChanged: (value) =>
                          setDialogState(() => requiresExpiry = value),
                      title: const Text(
                        'Requiere control de vencimiento',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    AppTextField(
                      label: 'Código del lote inicial',
                      hint: 'Opcional, predeterminado INICIAL',
                      controller: lot,
                    ),
                    const SizedBox(height: 10),
                    FormField<DateTime>(
                      validator: (_) =>
                          requiresExpiry &&
                              (int.tryParse(stock.text) ?? 0) > 0 &&
                              expiresAt == null
                          ? 'Selecciona el vencimiento del lote inicial.'
                          : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(Icons.event_outlined),
                            label: Text(
                              expiresAt == null
                                  ? 'Vencimiento del lote inicial'
                                  : 'Vence: ${_dateOnly(expiresAt!)}',
                            ),
                            onPressed: () async {
                              final now = DateTime.now();
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: now.add(const Duration(days: 180)),
                                firstDate: now.add(const Duration(days: 1)),
                                lastDate: now.add(const Duration(days: 3650)),
                              );
                              if (picked != null && context.mounted) {
                                setDialogState(() => expiresAt = picked);
                                field.didChange(picked);
                              }
                            },
                          ),
                          if (field.hasError)
                            Text(
                              field.errorText!,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                FocusScope.of(dialogContext).unfocus();
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (shouldSave == true && mounted) {
      final ok = await _actions.createProduct(
        name: name.text,
        brand: brand.text,
        presentation: presentation.text,
        category: category,
        price: double.tryParse(price.text.replaceAll(',', '.')) ?? 0,
        stock: int.tryParse(stock.text.trim()) ?? 0,
        description: description.text,
        unitOfMeasure: unit.text,
        requiresExpiry: requiresExpiry,
        categoryId: categoryId ?? '',
        code: code.text,
        concentration: concentration.text,
        material: material.text,
        size: size.text,
        unitsPerPackage: int.parse(units.text),
        lotCode: lot.text,
        expiresAt: expiresAt,
      );
      _showMessage(
        ok
            ? 'Producto creado correctamente.'
            : (_actions.error ?? 'No se pudo crear el producto.'),
      );
    }

    name.dispose();
    brand.dispose();
    presentation.dispose();
    price.dispose();
    stock.dispose();
    unit.dispose();
    description.dispose();
    code.dispose();
    concentration.dispose();
    material.dispose();
    size.dispose();
    units.dispose();
    lot.dispose();
  }

  Future<void> _showPriceDialog(DashboardProductStock product) async {
    final current = PharmaService.instance.productById(product.productId);
    final controller = TextEditingController(
      text: current == null ? '' : current.price.toStringAsFixed(2),
    );

    final shouldSave = await _inventoryDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Actualizar precio'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(product.name, style: AppText.label),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Nuevo precio (Bs)',
              isRequired: true,
              hint: '0.00',
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (shouldSave == true && mounted) {
      final value = double.tryParse(controller.text.replaceAll(',', '.')) ?? 0;
      final ok = await _actions.updatePrice(product.productId, value);
      _showMessage(
        ok
            ? 'Precio actualizado en ${formatBs(value)}.'
            : (_actions.error ?? 'No se pudo actualizar el precio.'),
      );
    }
    controller.dispose();
  }

  Future<void> _showEntryDialog(DashboardProductStock product) async {
    final quantity = TextEditingController();
    final lot = TextEditingController();
    DateTime? expiresAt;

    final shouldSave = await _inventoryDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ingreso de mercadería'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: AppText.label),
                const SizedBox(height: 4),
                Text('Stock actual: ${product.usable} u.', style: AppText.meta),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Cantidad que ingresa',
                  isRequired: true,
                  hint: '0',
                  controller: quantity,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  label: 'Código de lote (opcional)',
                  hint: 'Ej. L-2026-014',
                  controller: lot,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: now.add(const Duration(days: 180)),
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 3650)),
                      helpText: 'Fecha de vencimiento',
                    );
                    if (picked == null || !context.mounted) return;
                    setDialogState(() => expiresAt = picked);
                  },
                  icon: const Icon(Icons.event_outlined, size: 16),
                  label: Text(
                    expiresAt == null
                        ? 'Agregar vencimiento'
                        : 'Vence: ${_dateOnly(expiresAt!)}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );

    if (shouldSave == true && mounted) {
      final amount = int.tryParse(quantity.text.trim()) ?? 0;
      final ok = await _actions.registerEntry(
        product.productId,
        amount,
        lotCode: lot.text,
        expiresAt: expiresAt,
      );
      _showMessage(
        ok
            ? 'Ingreso registrado: +$amount u. de ${product.name}.'
            : (_actions.error ?? 'No se pudo registrar el ingreso.'),
      );
    }
    quantity.dispose();
    lot.dispose();
  }

  String _dateOnly(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final inventory = vm.inventory;
        final now = DateTime.now();
        final products = _filteredProducts(inventory);
        final lots = _filteredLots(inventory, now);

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: AdminScrollList(
              headerPrefix: SizedBox(
                height: kToolbarHeight,
                child: AppPageAppBar(
                  title: 'Inventario',
                  actions: [
                    if (PharmaService.instance.usesFirebase)
                      IconButton(
                        tooltip: 'Administrar catálogo',
                        icon: const Icon(Icons.edit_note),
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const AdminCatalogMaintenanceScreen(),
                            ),
                          );
                          if (mounted) await widget.viewModel.loadInventory();
                        },
                      ),
                    IconButton(
                      tooltip: 'Nuevo producto',
                      onPressed: _showCreateProduct,
                      icon: const Icon(Icons.add_box_outlined, size: 21),
                    ),
                    IconButton(
                      tooltip: 'Actualizar inventario',
                      onPressed: vm.loadingInventory
                          ? null
                          : () => vm.loadInventory(),
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              headerChildren: [
                const Text('CONTROL DE INVENTARIO', style: AppText.eyebrow),
                const SizedBox(height: 7),
                const Text('Existencias y vencimientos.', style: AppText.h1),
                const SizedBox(height: 6),
                const Text(
                  'El stock utilizable excluye los lotes vencidos y respeta el '
                  'umbral de cada producto.',
                  style: AppText.muted,
                ),
                const SizedBox(height: 14),
                _InventorySource(
                  inventory: inventory,
                  onRefresh: vm.loadInventory,
                  refreshing: vm.loadingInventory,
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in InventoryFilter.values) ...[
                        _FilterChip(
                          label: _filterLabel(filter),
                          selected: _filter == filter,
                          onTap: () => setState(() => _filter = filter),
                        ),
                        if (filter != InventoryFilter.values.last)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
              children: [
                if (vm.loadingInventory)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (inventory.error != null)
                  DashboardErrorSurface(
                    message: inventory.error!,
                    onRetry: vm.loadInventory,
                  )
                else if (!inventory.hasData)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Aún no hay información de inventario',
                      description:
                          inventory.note ??
                          'No se encontraron productos ni lotes en '
                              'lotes_productos.',
                      action: OutlinedButton(
                        onPressed: vm.loadInventory,
                        child: const Text('Volver a consultar'),
                      ),
                    ),
                  )
                else ...[
                  const Text('Resumen de stock', style: AppText.h3),
                  const SizedBox(height: 10),
                  _SummaryGrid(
                    items: [
                      (
                        'Agotados',
                        '${inventory.products.where((p) => p.level == StockLevel.agotado).length}',
                        Icons.remove_shopping_cart_outlined,
                        AppColors.danger,
                        AppColors.dangerBackground,
                      ),
                      (
                        'Stock bajo',
                        '${inventory.products.where((p) => p.level == StockLevel.bajo).length}',
                        Icons.warning_amber_rounded,
                        AppColors.pendingText,
                        AppColors.pendingBackground,
                      ),
                      (
                        'Disponibles',
                        '${inventory.products.where((p) => p.level == StockLevel.normal).length}',
                        Icons.check_circle_outline_rounded,
                        AppColors.successText,
                        AppColors.successBackground,
                      ),
                      (
                        'Lotes',
                        '${inventory.lots.length}',
                        Icons.inventory_2_outlined,
                        AppColors.primary,
                        AppColors.mint,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Productos', style: AppText.h3),
                      ),
                      TextButton.icon(
                        onPressed: _showCreateProduct,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Nuevo'),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${products.length} resultado(s)',
                        style: AppText.meta,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (products.isEmpty)
                    const DashboardSurface(
                      child: DashboardEmptyText(
                        icon: Icons.inventory_2_outlined,
                        text: 'No hay productos que coincidan con el filtro.',
                      ),
                    )
                  else
                    for (final product in products) ...[
                      _ProductStockTile(
                        product: product,
                        onPrice: () => _showPriceDialog(product),
                        onEntry: () => _showEntryDialog(product),
                      ),
                      if (product != products.last) const SizedBox(height: 9),
                    ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Lotes y vencimientos', style: AppText.h3),
                      ),
                      Text('${lots.length} lote(s)', style: AppText.meta),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (!inventory.hasLotData)
                    DashboardSurface(
                      child: DashboardEmptyText(
                        icon: Icons.event_busy_outlined,
                        text:
                            inventory.note ??
                            'No hay lotes registrados. La fecha de vencimiento '
                                'solo se evalúa cuando requiere_vencimiento es '
                                'verdadero.',
                      ),
                    )
                  else if (lots.isEmpty)
                    const DashboardSurface(
                      child: DashboardEmptyText(
                        icon: Icons.event_available_outlined,
                        text:
                            'No hay lotes que coincidan con el filtro de '
                            'vencimiento.',
                      ),
                    )
                  else
                    for (final lot in lots) ...[
                      _LotTile(lot: lot, now: now),
                      if (lot != lots.last) const SizedBox(height: 9),
                    ],
                  if (inventory.productsWithoutLots > 0) ...[
                    const SizedBox(height: 14),
                    Text(
                      '${inventory.productsWithoutLots} producto(s) del '
                      'catálogo no tienen lotes registrados; su stock no se '
                      'contabiliza para evitar datos duplicados.',
                      style: AppText.meta.copyWith(fontSize: 10),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'Umbral de stock bajo: '
                    '${inventory.lowStockThreshold} unidades, salvo que el '
                    'producto defina stock_minimo o umbral_stock.',
                    style: AppText.meta.copyWith(fontSize: 10),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  List<DashboardProductStock> _filteredProducts(DashboardInventory inventory) {
    return switch (_filter) {
      InventoryFilter.agotados =>
        inventory.products
            .where((product) => product.level == StockLevel.agotado)
            .toList(),
      InventoryFilter.bajo =>
        inventory.products
            .where((product) => product.level == StockLevel.bajo)
            .toList(),
      _ => inventory.products,
    };
  }

  List<DashboardLot> _filteredLots(DashboardInventory inventory, DateTime now) {
    if (!inventory.hasLotData) return const [];
    return inventory.lots.where((lot) {
      if (lot.quantity <= 0) return false;
      final days = lot.daysToExpire(now);
      return switch (_filter) {
        InventoryFilter.vencidos => days != null && days < 0,
        InventoryFilter.porVencer => days != null && days >= 0 && days <= 90,
        _ => true,
      };
    }).toList()..sort((a, b) {
      final aDate = a.expiresAt;
      final bDate = b.expiresAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return aDate.compareTo(bDate);
    });
  }

  String _filterLabel(InventoryFilter filter) {
    return switch (filter) {
      InventoryFilter.todos => 'Todos',
      InventoryFilter.agotados => 'Agotados',
      InventoryFilter.bajo => 'Stock bajo',
      InventoryFilter.vencidos => 'Vencidos',
      InventoryFilter.porVencer => 'Por vencer',
    };
  }
}

class _InventorySource extends StatelessWidget {
  const _InventorySource({
    required this.inventory,
    required this.onRefresh,
    required this.refreshing,
  });

  final DashboardInventory inventory;
  final VoidCallback onRefresh;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (inventory.origin) {
      InventoryOrigin.firestore => (
        'lotes_productos · Firestore',
        AppColors.successText,
        AppColors.successBackground,
      ),
      InventoryOrigin.local => (
        'Stock local de demostración',
        AppColors.pendingText,
        AppColors.pendingBackground,
      ),
      InventoryOrigin.permissionDenied => (
        'Permisos denegados para el inventario',
        AppColors.danger,
        AppColors.dangerBackground,
      ),
      InventoryOrigin.unavailable => (
        'Inventario no disponible',
        AppColors.danger,
        AppColors.dangerBackground,
      ),
      InventoryOrigin.loading => (
        'Cargando inventario…',
        AppColors.muted,
        AppColors.background,
      ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Actualizar inventario',
            visualDensity: VisualDensity.compact,
            onPressed: refreshing ? null : onRefresh,
            icon: refreshing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.items});

  final List<(String, String, IconData, Color, Color)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 9) / 2;
        return Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: DashboardKpiCard(
                  label: item.$1,
                  value: item.$2,
                  icon: item.$3,
                  accent: item.$4,
                  background: item.$5,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProductStockTile extends StatelessWidget {
  const _ProductStockTile({
    required this.product,
    required this.onPrice,
    required this.onEntry,
  });

  final DashboardProductStock product;
  final VoidCallback onPrice;
  final VoidCallback onEntry;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (product.level) {
      StockLevel.agotado => (
        'Agotado',
        AppColors.danger,
        AppColors.dangerBackground,
      ),
      StockLevel.bajo => (
        'Stock bajo',
        AppColors.pendingText,
        AppColors.pendingBackground,
      ),
      StockLevel.normal => (
        'Disponible',
        AppColors.successText,
        AppColors.successBackground,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${product.category} · ${product.lotCount} lote(s)',
            style: AppText.meta.copyWith(fontSize: 9.5),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Disponible: ${product.usable} u.',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                'Umbral: ${product.threshold}',
                style: AppText.meta.copyWith(fontSize: 9.5),
              ),
            ],
          ),
          if (product.expired > 0 || product.nextExpiration != null) ...[
            const SizedBox(height: 5),
            Wrap(
              spacing: 8,
              runSpacing: 3,
              children: [
                if (product.expired > 0)
                  Text(
                    '${product.expired} u. vencidas excluidas',
                    style: AppText.meta.copyWith(
                      fontSize: 9.5,
                      color: AppColors.danger,
                    ),
                  ),
                if (product.nextExpiration != null)
                  Text(
                    'Próximo vencimiento: ${_date(product.nextExpiration!)}',
                    style: AppText.meta.copyWith(fontSize: 9.5),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPrice,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    minimumSize: Size.zero,
                  ),
                  icon: const Icon(Icons.sell_outlined, size: 14),
                  label: const Text('Precio', style: TextStyle(fontSize: 10.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onEntry,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    minimumSize: Size.zero,
                  ),
                  icon: const Icon(Icons.add_box_outlined, size: 14),
                  label: const Text(
                    'Ingreso',
                    style: TextStyle(fontSize: 10.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _date(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

class _LotTile extends StatelessWidget {
  const _LotTile({required this.lot, required this.now});

  final DashboardLot lot;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final days = lot.daysToExpire(now);
    final expired = days != null && days < 0;
    final soon = days != null && days >= 0 && days <= 30;
    final color = expired
        ? AppColors.danger
        : (soon ? AppColors.pendingText : AppColors.successText);
    final background = expired
        ? AppColors.dangerBackground
        : (soon ? AppColors.pendingBackground : AppColors.successBackground);
    final expiryLabel = lot.expiresAt == null
        ? 'Sin fecha de vencimiento'
        : _date(lot.expiresAt!);
    final statusLabel = days == null
        ? 'No requiere control'
        : (expired
              ? 'Vencido hace ${days.abs()} día(s)'
              : 'Vence en $days día(s)');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: Icon(
              expired
                  ? Icons.event_busy_rounded
                  : Icons.event_available_outlined,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lot.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (lot.lotCode.isNotEmpty) 'Lote ${lot.lotCode}',
                    '${lot.quantity} u.',
                    lot.category,
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.meta.copyWith(fontSize: 9.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                expiryLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(statusLabel, style: AppText.meta.copyWith(fontSize: 8.5)),
            ],
          ),
        ],
      ),
    );
  }

  String _date(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
