import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/pharma_service.dart';
import '../../data/mappers/firestore_product_fields.dart';
import '../../theme/app_theme.dart';

/// Herramientas de mantenimiento; conserva los lotes y documentos históricos.
class AdminCatalogMaintenanceScreen extends StatefulWidget {
  const AdminCatalogMaintenanceScreen({super.key, this.collectionStreams});

  final Map<String, Stream<QuerySnapshot<Map<String, dynamic>>>>?
  collectionStreams;
  @override
  State<AdminCatalogMaintenanceScreen> createState() => _MaintenanceState();
}

class _MaintenanceState extends State<AdminCatalogMaintenanceScreen> {
  final service = PharmaService.instance;
  late final streams =
      widget.collectionStreams ??
      {
        for (final name in ['productos', 'categorias', 'lotes_productos'])
          name: service.watchInventoryCollection(name),
      };
  int section = 0;
  String query = '';
  bool busy = false;
  Map<String, String> categoryNames = {};
  final subscriptions =
      <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
  final snapshots = <String, QuerySnapshot<Map<String, dynamic>>>{};
  final errors = <String, Object>{};
  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final entry in streams.entries) {
      subscriptions.add(
        entry.value.listen(
          (snapshot) {
            if (!mounted) return;
            setState(() {
              snapshots[entry.key] = snapshot;
              errors.remove(entry.key);
              if (entry.key == 'categorias') {
                categoryNames = {
                  for (final doc in snapshot.docs)
                    doc.id: (doc.data()['nombre'] ?? doc.id).toString(),
                };
              }
            });
          },
          onError: (Object error) {
            if (mounted) setState(() => errors[entry.key] = error);
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final subscription in subscriptions) {
      subscription.cancel();
    }
    searchController.dispose();
    super.dispose();
  }

  String availability = 'Todos';
  String get collection =>
      ['productos', 'categorias', 'lotes_productos'][section];

  Future<void> run(Future<String?> Function() action) async {
    setState(() => busy = true);
    String? error;
    try {
      error = await action();
    } catch (e) {
      error = 'No se pudo completar: $e';
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? 'Cambios guardados.')));
  }

  Future<void> edit(DocumentSnapshot<Map<String, dynamic>>? doc) async {
    final data = doc?.data() ?? {};
    final categoryMode = section == 1;
    final lotMode = section == 2;
    final fields = lotMode
        ? ['ajuste', 'motivo']
        : categoryMode
        ? ['nombre', 'descripcion']
        : [
            'nombre',
            'codigo',
            'marca',
            'descripcion',
            'presentacion',
            'concentracion',
            'material',
            'talla',
            'unidad_medida',
            'unidad_por_envase',
            'precio',
          ];
    final controllers = {
      for (final key in fields)
        key: TextEditingController(
          text: key == 'unidad_medida'
              ? FirestoreProductFields.unit(data)
              : (data[key] ?? '').toString(),
        ),
    };
    bool active = data['estado'] != false;
    bool expiry = data['requiere_vencimiento'] == true;
    String? categoryId = data['categoria_id'] as String?;
    Map<String, String> categories = {};
    if (!categoryMode && !lotMode) {
      try {
        categories = await service.inventoryCategories();
      } catch (_) {
        for (final controller in controllers.values) {
          controller.dispose();
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'No se pudieron cargar las categorías. Revisa la conexión.',
              ),
            ),
          );
        }
        return;
      }
    }
    if (!mounted) {
      for (final controller in controllers.values) {
        controller.dispose();
      }
      return;
    }
    if (!categories.containsKey(categoryId)) {
      categoryId = categories.keys.firstOrNull;
    }
    final form = GlobalKey<FormState>();
    const requiredInputs = [
      'nombre',
      'presentacion',
      'unidad_medida',
      'motivo',
      'ajuste',
      'unidad_por_envase',
      'precio',
    ];
    Widget input(String key) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controllers[key],
        decoration: InputDecoration(
          labelText:
              '${labels[key] ?? key}${requiredInputs.contains(key) ? ' *' : ''}',
        ),
        textInputAction: TextInputAction.next,
        keyboardType: ['ajuste', 'precio', 'unidad_por_envase'].contains(key)
            ? const TextInputType.numberWithOptions(signed: true, decimal: true)
            : TextInputType.text,
        validator: (value) {
          if ([
                'nombre',
                'presentacion',
                'unidad_medida',
                'motivo',
              ].contains(key) &&
              (value ?? '').trim().isEmpty) {
            return 'Campo obligatorio';
          }
          if (key == 'ajuste' && (int.tryParse(value ?? '') ?? 0) == 0) {
            return 'Ingresa un entero distinto de cero';
          }
          if (key == 'unidad_por_envase' &&
              (int.tryParse(value ?? '') ?? 0) <= 0) {
            return 'Ingresa un entero positivo';
          }
          if (key == 'precio') {
            final n = double.tryParse((value ?? '').replaceAll(',', '.'));
            if (n == null || !n.isFinite || n <= 0) {
              return 'Precio inválido';
            }
          }
          return null;
        },
      ),
    );
    final route = DialogRoute<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            lotMode
                ? 'Ajuste justificado: ${doc!.id}'
                : categoryMode
                ? 'Categoría'
                : 'Editar ${doc!.id}',
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (lotMode)
                      const Text(
                        'Usa una cantidad con signo. El ajuste modifica solo stock disponible; las asignaciones de pedidos se conservan.',
                      ),
                    for (final key in fields.where(
                      (key) =>
                          ![
                            'codigo',
                            'marca',
                            'descripcion',
                            'concentracion',
                            'material',
                            'talla',
                          ].contains(key) ||
                          categoryMode ||
                          lotMode,
                    ))
                      input(key),
                    if (!categoryMode && !lotMode)
                      ExpansionTile(
                        title: const Text('Detalles opcionales'),
                        children: [
                          for (final key in [
                            'codigo',
                            'marca',
                            'descripcion',
                            'concentracion',
                            'material',
                            'talla',
                          ])
                            input(key),
                        ],
                      ),
                    if (!categoryMode && !lotMode) ...[
                      DropdownButtonFormField<String>(
                        initialValue: categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                        items: categories.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => categoryId = value,
                        validator: (value) =>
                            value == null ? 'Selecciona una categoría' : null,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Requiere vencimiento'),
                        value: expiry,
                        onChanged: (v) => update(() => expiry = v),
                      ),
                    ],
                    if (!lotMode)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Activo'),
                        value: active,
                        onChanged: (v) => update(() => active = v),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) Navigator.pop(context, true);
              },
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );
    final save = await Navigator.of(context).push(route);
    await route.completed;
    final values = {
      for (final e in controllers.entries) e.key: e.value.text.trim(),
    };
    for (final c in controllers.values) {
      c.dispose();
    }
    if (save != true || !mounted) return;
    await run(
      () => lotMode
          ? service.adjustInventory(
              doc!.id,
              int.parse(values['ajuste']!),
              values['motivo']!,
            )
          : categoryMode
          ? service.saveInventoryCategory(
              doc?.id,
              values['nombre']!,
              values['descripcion']!,
              active,
            )
          : service.saveInventoryProduct(doc!.id, {
              ...values,
              'precio': double.parse(values['precio']!.replaceAll(',', '.')),
              'unidad_por_envase': int.parse(values['unidad_por_envase']!),
              'categoria_id': categoryId,
              'estado': active,
              'requiere_vencimiento': expiry,
            }),
    );
  }

  static const labels = {
    'nombre': 'Nombre',
    'descripcion': 'Descripción',
    'codigo': 'Código comercial',
    'marca': 'Marca',
    'presentacion': 'Presentación',
    'concentracion': 'Concentración (si corresponde)',
    'material': 'Material (si corresponde)',
    'talla': 'Talla (si corresponde)',
    'unidad_medida': 'Unidad de venta',
    'unidad_por_envase': 'Unidades por envase',
    'precio': 'Precio',
    'ajuste': 'Cantidad a sumar o restar',
    'motivo': 'Motivo obligatorio',
  };

  static const sectionNames = ['Productos', 'Categorías', 'Lotes'];
  static const sectionIcons = [
    Icons.inventory_2_outlined,
    Icons.category_outlined,
    Icons.layers_outlined,
  ];

  List<QueryDocumentSnapshot<Map<String, dynamic>>> get visibleDocs {
    final docs =
        snapshots[collection]?.docs.where((doc) {
          final d = doc.data();
          return (availability == 'Todos' ||
                  (d['estado'] != false) == (availability == 'Activos')) &&
              [
                doc.id,
                d['nombre'],
                d['codigo'],
                d['categoria'],
                d['categoria_id'],
                categoryNames[d['categoria_id']],
                d['producto_id'],
                d['codigo_lote'],
                d['numero_lote'],
              ].join(' ').toLowerCase().contains(query);
        }).toList() ??
        [];
    docs.sort(
      (a, b) => (a.data()['nombre'] ?? a.id).toString().toLowerCase().compareTo(
        (b.data()['nombre'] ?? b.id).toString().toLowerCase(),
      ),
    );
    return docs;
  }

  Widget _status(bool active) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: active ? AppColors.successBackground : AppColors.background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      active ? 'Activo' : 'Inactivo',
      style: AppText.meta.copyWith(
        color: active ? AppColors.successText : AppColors.muted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _record(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final active = d['estado'] != false;
    final title =
        (d['nombre'] ?? d['codigo_lote'] ?? d['numero_lote'] ?? doc.id)
            .toString();
    final description = (d['descripcion'] ?? '').toString().trim();
    final date = d['fecha_vencimiento'];
    final metadata = section == 2
        ? '${d['producto_nombre'] ?? d['producto_id'] ?? 'Producto'} · Disponible: ${d['cantidad_disponible'] ?? 0}\nVencimiento: ${date is Timestamp ? date.toDate().toString().split(' ').first : 'No aplica'}'
        : section == 0
        ? '${categoryNames[d['categoria_id']] ?? d['categoria'] ?? 'Sin categoría'}${d['precio'] is num ? ' · Bs ${(d['precio'] as num).toStringAsFixed(2)}' : ''}'
        : description.isEmpty
        ? 'Organiza los productos de tu catálogo.'
        : description;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                sectionIcons[section],
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doc.id, style: AppText.meta),
                  const SizedBox(height: 4),
                  Text(title, style: AppText.h3),
                  const SizedBox(height: 7),
                  Text(
                    metadata,
                    style: AppText.muted,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _status(active),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: busy ? null : () => edit(doc),
                        icon: Icon(
                          section == 2
                              ? Icons.tune_rounded
                              : Icons.edit_outlined,
                          size: 17,
                        ),
                        label: Text(
                          section == 2 ? 'Ajustar inventario' : 'Editar',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notice(IconData icon, String title, String description) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        Icon(icon, size: 38, color: AppColors.primary),
        const SizedBox(height: 14),
        Text(title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(description, textAlign: TextAlign.center, style: AppText.muted),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final docs = visibleDocs;
    final all = snapshots[collection]?.docs;
    final activeCount =
        all?.where((doc) => doc.data()['estado'] != false).length ?? 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Administrar catálogo')),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryDark, AppColors.primary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.dashboard_customize_outlined,
                            size: 29,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Tu catálogo, en orden',
                            style: AppText.h2.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Gestiona tus productos, categorías y existencias desde un solo lugar.',
                            style: AppText.body.copyWith(
                              color: Colors.white.withValues(alpha: .86),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
                              child: ChoiceChip(
                                showCheckmark: false,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                label: SizedBox(
                                  width: double.infinity,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        sectionIcons[i],
                                        size: 21,
                                        color: section == i
                                            ? AppColors.primary
                                            : AppColors.muted,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        sectionNames[i],
                                        style: AppText.label.copyWith(
                                          color: section == i
                                              ? AppColors.primary
                                              : AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                selected: section == i,
                                selectedColor: AppColors.mint,
                                backgroundColor: AppColors.surface,
                                side: BorderSide(
                                  color: section == i
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                                onSelected: busy
                                    ? null
                                    : (_) => setState(() {
                                        section = i;
                                        query = '';
                                        searchController.clear();
                                        availability = 'Todos';
                                      }),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(sectionNames[section], style: AppText.h2),
                    const SizedBox(height: 5),
                    Text(
                      all == null
                          ? 'Cargando registros…'
                          : '${all.length} registros · $activeCount activos',
                      style: AppText.muted,
                    ),
                    if (section == 1) ...[
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: busy ? null : () => edit(null),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Nueva categoría'),
                      ),
                    ],
                    const SizedBox(height: 18),
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: section == 1
                            ? 'Buscar categoría o ID'
                            : 'Buscar nombre, código o ID',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpiar búsqueda',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => setState(() {
                                  searchController.clear();
                                  query = '';
                                }),
                              ),
                      ),
                      onChanged: (value) =>
                          setState(() => query = value.toLowerCase().trim()),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final value in ['Todos', 'Activos', 'Inactivos'])
                          FilterChip(
                            label: Text(value),
                            selected: availability == value,
                            onSelected: (_) =>
                                setState(() => availability = value),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: LinearProgressIndicator(),
                      ),
                    if (errors.containsKey(collection))
                      _notice(
                        Icons.cloud_off_outlined,
                        'No se pudieron cargar los registros',
                        'Revisa tu conexión y los permisos de tu cuenta. Los datos se actualizarán al recuperar la conexión.',
                      )
                    else if (all == null)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (docs.isEmpty)
                      _notice(
                        Icons.search_off_rounded,
                        'Sin resultados.',
                        query.isNotEmpty || availability != 'Todos'
                            ? 'Prueba otra búsqueda o cambia los filtros.'
                            : 'Todavía no hay registros en esta sección.',
                      ),
                  ],
                ),
              ),
            ),
            if (all != null && !errors.containsKey(collection))
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) => _record(docs[index]),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }
}
