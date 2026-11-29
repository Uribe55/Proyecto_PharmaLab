import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/pharma_service.dart';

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
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? categorySubscription;

  @override
  void initState() {
    super.initState();
    categorySubscription = streams['categorias']!.listen((snapshot) {
      if (!mounted) return;
      setState(
        () => categoryNames = {
          for (final doc in snapshot.docs)
            doc.id: (doc.data()['nombre'] ?? doc.id).toString(),
        },
      );
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    categorySubscription?.cancel();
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
            'unidadMedida',
            'unidad_por_envase',
            'precio',
          ];
    final controllers = {
      for (final key in fields)
        key: TextEditingController(text: (data[key] ?? '').toString()),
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
    Widget input(String key) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controllers[key],
        decoration: InputDecoration(labelText: labels[key] ?? key),
        keyboardType: ['ajuste', 'precio', 'unidad_por_envase'].contains(key)
            ? const TextInputType.numberWithOptions(signed: true, decimal: true)
            : TextInputType.text,
        validator: (value) {
          if ([
                'nombre',
                'presentacion',
                'unidadMedida',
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
    'unidadMedida': 'Unidad de venta',
    'unidad_por_envase': 'Unidades por envase',
    'precio': 'Precio',
    'ajuste': 'Cantidad a sumar o restar',
    'motivo': 'Motivo obligatorio',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Administrar catálogo')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < 3; i++)
                ChoiceChip(
                  label: Text(['Productos', 'Categorías', 'Lotes'][i]),
                  selected: section == i,
                  onSelected: busy
                      ? null
                      : (_) => setState(() {
                          section = i;
                          query = '';
                          availability = 'Todos';
                        }),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar nombre, código, categoría o ID',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => query = v.toLowerCase().trim()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButton<String>(
            value: availability,
            isExpanded: true,
            items: [
              'Todos',
              'Activos',
              'Inactivos',
            ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => availability = v!),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (section == 1)
          TextButton.icon(
            onPressed: busy ? null : () => edit(null),
            icon: const Icon(Icons.add),
            label: const Text('Nueva categoría'),
          ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: streams[collection],
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('No se pudo cargar: ${snapshot.error}'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs.where((doc) {
                final d = doc.data();
                return (availability == 'Todos' ||
                        (d['estado'] != false) ==
                            (availability == 'Activos')) &&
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
              }).toList();
              if (docs.isEmpty) {
                return const Center(child: Text('Sin resultados.'));
              }
              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final d = doc.data();
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    child: ListTile(
                      title: Text(
                        '${d['nombre'] ?? d['codigo_lote'] ?? d['numero_lote'] ?? doc.id}',
                      ),
                      subtitle: Text(
                        section == 2
                            ? '${doc.id} · ${d['producto_id']}\nDisponible: ${d['cantidad_disponible']}\nVencimiento: ${d['fecha_vencimiento'] is Timestamp ? (d['fecha_vencimiento'] as Timestamp).toDate().toString().split(' ').first : 'No aplica'}'
                            : '${doc.id} · ${d['estado'] == false ? 'Inactivo' : 'Activo'}',
                      ),
                      trailing: IconButton(
                        tooltip: section == 2 ? 'Ajustar inventario' : 'Editar',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: busy ? null : () => edit(doc),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
