
import 'package:material_ui/material_ui.dart';

import '../../core/services/provider_services_service.dart';
import '../../core/theme/app_colors.dart';

class ProviderServicesScreen extends StatefulWidget {
  const ProviderServicesScreen({super.key});

  @override
  State<ProviderServicesScreen> createState() =>
      _ProviderServicesScreenState();
}

class _ProviderServicesScreenState extends State<ProviderServicesScreen> {
  final ProviderServicesService _service = ProviderServicesService();

  List<Map<String, dynamic>> _services = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  // =========================================================
  // CARGAR SERVICIOS
  // =========================================================

  Future<void> _loadServices() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _service.getMyServices();

      if (!mounted) return;

      setState(() {
        _services = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  // =========================================================
  // ABRIR FORMULARIO
  // =========================================================

  Future<void> _openServiceForm({
    Map<String, dynamic>? item,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return _ServiceFormDialog(
          service: _service,
          item: item,
        );
      },
    );

    if (!mounted || saved != true) return;

    await _loadServices();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Servicio guardado correctamente'),
      ),
    );
  }

  // =========================================================
  // DESACTIVAR SERVICIO
  // =========================================================

  Future<void> _deleteService(
    Map<String, dynamic> item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Desactivar servicio'),
          content: Text(
            '¿Deseas dejar de ofrecer "${item['name']}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Desactivar'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _service.deleteService(
        item['id'].toString(),
      );

      if (!mounted) return;

      await _loadServices();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Servicio desactivado correctamente'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al desactivar el servicio: $e'),
        ),
      );
    }
  }

  // =========================================================
  // CONSTRUIR PANTALLA
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text('Mis servicios'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.darkGreen,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadServices,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openServiceForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo servicio'),
      ),

      body: _buildBody(),
    );
  }

  // =========================================================
  // CONTENIDO PRINCIPAL
  // =========================================================

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 45,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadServices,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_services.isEmpty) {
      return const Center(
        child: Text(
          'Aún no tienes servicios registrados.',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        100,
      ),
      itemCount: _services.length,
      separatorBuilder: (context, index) {
        return const SizedBox(height: 12);
      },
      itemBuilder: (context, index) {
        final item = _services[index];

        return _buildServiceCard(item);
      },
    );
  }

  // =========================================================
  // TARJETA DE SERVICIO
  // =========================================================

  Widget _buildServiceCard(
    Map<String, dynamic> item,
  ) {
    return Card(
      color: AppColors.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item['name']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkGreen,
                    ),
                  ),
                ),

                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openServiceForm(item: item);
                    } else if (value == 'delete') {
                      _deleteService(item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Editar'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Desactivar'),
                    ),
                  ],
                ),
              ],
            ),

            Text(
              item['category']?.toString() ?? '',
              style: TextStyle(
                color: AppColors.textSecondary,
              ),
            ),

            if ((item['description'] ?? '')
                .toString()
                .isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                item['description'].toString(),
              ),
            ],

            const SizedBox(height: 12),

            Row(
              children: [
                const Icon(
                  Icons.attach_money,
                  size: 18,
                  color: AppColors.primary,
                ),

                Text(
                  '\$ ${item['price'] ?? '0'} COP',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const Spacer(),

                const Icon(
                  Icons.schedule,
                  size: 18,
                  color: AppColors.primary,
                ),

                const SizedBox(width: 4),

                Text(
                  '${item['duration'] ?? 0} min',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================
// FORMULARIO INDEPENDIENTE DE SERVICIOS
// =============================================================

class _ServiceFormDialog extends StatefulWidget {
  final ProviderServicesService service;
  final Map<String, dynamic>? item;

  const _ServiceFormDialog({
    required this.service,
    this.item,
  });

  @override
  State<_ServiceFormDialog> createState() =>
      _ServiceFormDialogState();
}

class _ServiceFormDialogState
    extends State<_ServiceFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;

  final List<String> _categories = [
    'Consulta',
    'Peluquería',
    'Paseos',
    'Guardería',
    'Otro',
  ];

  late String _category;

  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    final item = widget.item;

    _nameController = TextEditingController(
      text: item?['name']?.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: item?['description']?.toString() ?? '',
    );

    _priceController = TextEditingController(
      text: item?['price']?.toString() ?? '',
    );

    _durationController = TextEditingController(
      text: item?['duration']?.toString() ?? '30',
    );

    final savedCategory =
        item?['category']?.toString() ?? 'Consulta';

    _category = _categories.contains(savedCategory)
        ? savedCategory
        : 'Otro';
  }

  // =========================================================
  // GUARDAR SERVICIO
  // =========================================================

  Future<void> _saveService() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final price = double.tryParse(
      _priceController.text.trim().replaceAll(',', '.'),
    );

    final duration = int.tryParse(
      _durationController.text.trim(),
    );

    if (price == null || duration == null) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      if (widget.item == null) {
        // CREAR SERVICIO
        await widget.service.createService(
          name: _nameController.text.trim(),
          category: _category,
          description: _descriptionController.text.trim(),
          price: price,
          duration: duration,
        );
      } else {
        // ACTUALIZAR SERVICIO
        await widget.service.updateService(
          id: widget.item!['id'].toString(),
          name: _nameController.text.trim(),
          category: _category,
          description: _descriptionController.text.trim(),
          price: price,
          duration: duration,
        );
      }

      if (!mounted) return;

      // Cerramos el diálogo y devolvemos confirmación.
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _error = 'No se pudo guardar el servicio: $e';
      });
    }
  }

  // =========================================================
  // LIBERAR CONTROLADORES
  // =========================================================

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();

    super.dispose();
  }

  // =========================================================
  // CONSTRUIR DIÁLOGO
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: AppColors.surface,

        title: Text(
          widget.item == null
              ? 'Nuevo servicio'
              : 'Editar servicio',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // NOMBRE
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del servicio',
                    prefixIcon: Icon(Icons.medical_services_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el nombre';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // CATEGORÍA
                DropdownButtonFormField<String>(
                  value: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: _categories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value == null) return;

                          setState(() {
                            _category = value;
                          });
                        },
                ),

                const SizedBox(height: 12),

                // DESCRIPCIÓN
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),

                const SizedBox(height: 12),

                // PRECIO
                TextFormField(
                  controller: _priceController,
                  enabled: !_isSaving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Precio (COP)',
                    prefixText: '\$ ',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  validator: (value) {
                    final price = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );

                    if (price == null || price <= 0) {
                      return 'Ingresa un precio válido';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // DURACIÓN
                TextFormField(
                  controller: _durationController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duración (minutos)',
                    prefixIcon: Icon(Icons.schedule),
                  ),
                  validator: (value) {
                    final duration = int.tryParse(
                      (value ?? '').trim(),
                    );

                    if (duration == null || duration <= 0) {
                      return 'Ingresa una duración válida';
                    }

                    return null;
                  },
                ),

                // ERROR
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () {
                    Navigator.of(context).pop(false);
                  },
            child: const Text('Cancelar'),
          ),

          ElevatedButton(
            onPressed: _isSaving ? null : _saveService,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
