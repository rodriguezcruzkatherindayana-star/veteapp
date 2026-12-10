import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

import '../../core/services/pets_service.dart';

import '../reservations/reservations_screen.dart';
import '../home/home_screen.dart';

class PetsScreen extends StatefulWidget {
  const PetsScreen({super.key});

  @override
  State<PetsScreen> createState() => _PetsScreenState();
}

class _PetsScreenState extends State<PetsScreen> {
  int _selectedIndex = 1;

  final PetsService _petsService = PetsService();

  List<Map<String, dynamic>> _pets = [];

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  Future<void> _loadPets() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final pets = await _petsService.getPets();

      if (!mounted) return;

      setState(() {
        _pets = pets;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _displayType(String? type) {
    switch (type) {
      case 'DOG':
        return 'Perro';
      case 'CAT':
        return 'Gato';
      case 'BIRD':
        return 'Ave';
      case 'OTHER':
        return 'Otro';
      default:
        return type ?? 'Mascota';
    }
  }

  String _calculateAge(dynamic birthDate) {
    if (birthDate == null) return 'Edad no registrada';

    final date = DateTime.tryParse(birthDate.toString());
    if (date == null) return 'Edad no registrada';

    final today = DateTime.now();

    int years = today.year - date.year;
    int months = today.month - date.month;

    if (today.day < date.day) months--;

    if (months < 0) {
      years--;
      months += 12;
    }

    if (years > 0) {
      return '$years ${years == 1 ? 'año' : 'años'}';
    }

    if (months > 0) {
      return '$months ${months == 1 ? 'mes' : 'meses'}';
    }

    return 'Menos de un mes';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addPet() async {
    final nameController = TextEditingController();
    final breedController = TextEditingController();
    final birthDateController = TextEditingController();

    String selectedType = 'DOG';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refreshDialog) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Agregar mascota',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGreen,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _formField(nameController, 'Nombre de tu mascota'),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: selectedType,
                      decoration: InputDecoration(
                        labelText: 'Tipo de mascota',
                        filled: true,
                        fillColor: AppColors.softGreen,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'DOG', child: Text('Perro')),
                        DropdownMenuItem(value: 'CAT', child: Text('Gato')),
                        DropdownMenuItem(value: 'BIRD', child: Text('Ave')),
                        DropdownMenuItem(value: 'OTHER', child: Text('Otro')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          refreshDialog(() {
                            selectedType = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),
                    _formField(breedController, 'Raza'),
                    const SizedBox(height: 12),

                    TextField(
                      controller: birthDateController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Fecha de nacimiento',
                        hintText: 'Seleccionar fecha',
                        filled: true,
                        fillColor: AppColors.softGreen,
                        suffixIcon: const Icon(Icons.calendar_month),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onTap: () async {
                        final selectedDate = await showDatePicker(
                          context: dialogContext,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );

                        if (selectedDate != null) {
                          birthDateController.text =
                              '${selectedDate.year}-'
                              '${selectedDate.month.toString().padLeft(2, '0')}-'
                              '${selectedDate.day.toString().padLeft(2, '0')}';
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          final breed = breedController.text.trim();
                          final birthDateText = birthDateController.text.trim();

                          if (name.isEmpty ||
                              breed.isEmpty ||
                              birthDateText.isEmpty) {
                            _showMessage('Completa todos los campos.');
                            return;
                          }

                          final birthDate = DateTime.tryParse(birthDateText);

                          if (birthDate == null ||
                              birthDate.isAfter(DateTime.now())) {
                            _showMessage('Selecciona una fecha válida.');
                            return;
                          }

                          setState(() => _isSaving = true);

                          try {
                            await _petsService.addPet(
                              name: name,
                              type: selectedType,
                              breed: breed,
                              birthDate: birthDate,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            await _loadPets();

                            if (!mounted) return;

                            _showMessage('$name se agregó a tu familia.');
                          } catch (error) {
                            if (!mounted) return;

                            _showMessage(
                              error.toString().replaceFirst('Exception: ', ''),
                            );
                          } finally {
                            if (mounted) {
                              setState(() => _isSaving = false);
                            }
                          }
                        },
                  child: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar mascota'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _formField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(fontSize: 12),
        filled: true,
        fillColor: AppColors.softGreen,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Future<void> _editPet(Map<String, dynamic> pet) async {
    final id = pet['id']?.toString() ?? '';
    if (id.isEmpty) {
      _showMessage('No se encontró el identificador de la mascota.');
      return;
    }

    final nameController = TextEditingController(
      text: pet['name']?.toString() ?? '',
    );
    final breedController = TextEditingController(
      text: pet['breed']?.toString() ?? '',
    );

    final originalBirthDate = DateTime.tryParse(
      pet['birthDate']?.toString() ?? '',
    );

    final birthDateController = TextEditingController(
      text: originalBirthDate == null
          ? ''
          : '${originalBirthDate.year}-'
                '${originalBirthDate.month.toString().padLeft(2, '0')}-'
                '${originalBirthDate.day.toString().padLeft(2, '0')}',
    );

    String selectedType = pet['type']?.toString() ?? 'DOG';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refreshDialog) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Editar mascota',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGreen,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _formField(nameController, 'Nombre de tu mascota'),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      decoration: InputDecoration(
                        labelText: 'Tipo de mascota',
                        filled: true,
                        fillColor: AppColors.softGreen,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'DOG', child: Text('Perro')),
                        DropdownMenuItem(value: 'CAT', child: Text('Gato')),
                        DropdownMenuItem(value: 'BIRD', child: Text('Ave')),
                        DropdownMenuItem(value: 'OTHER', child: Text('Otro')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          refreshDialog(() => selectedType = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    _formField(breedController, 'Raza'),
                    const SizedBox(height: 12),
                    TextField(
                      controller: birthDateController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: 'Fecha de nacimiento',
                        hintText: 'Seleccionar fecha',
                        filled: true,
                        fillColor: AppColors.softGreen,
                        suffixIcon: const Icon(Icons.calendar_month),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onTap: () async {
                        final selectedDate = await showDatePicker(
                          context: dialogContext,
                          initialDate:
                              originalBirthDate != null &&
                                  !originalBirthDate.isAfter(DateTime.now())
                              ? originalBirthDate
                              : DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );

                        if (selectedDate != null) {
                          birthDateController.text =
                              '${selectedDate.year}-'
                              '${selectedDate.month.toString().padLeft(2, '0')}-'
                              '${selectedDate.day.toString().padLeft(2, '0')}';
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          final breed = breedController.text.trim();
                          final birthDateText = birthDateController.text.trim();

                          if (name.isEmpty || breed.isEmpty) {
                            _showMessage('Completa el nombre y la raza.');
                            return;
                          }

                          final birthDate = birthDateText.isEmpty
                              ? null
                              : DateTime.tryParse(birthDateText);

                          if (birthDateText.isNotEmpty &&
                              (birthDate == null ||
                                  birthDate.isAfter(DateTime.now()))) {
                            _showMessage('Selecciona una fecha válida.');
                            return;
                          }

                          setState(() => _isSaving = true);

                          try {
                            await _petsService.updatePet(
                              id,
                              name: name,
                              type: selectedType,
                              breed: breed,
                              birthDate: birthDate,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            await _loadPets();

                            if (!mounted) return;
                            _showMessage('$name se actualizó correctamente.');
                          } catch (error) {
                            if (!mounted) return;
                            _showMessage(
                              error.toString().replaceFirst('Exception: ', ''),
                            );
                          } finally {
                            if (mounted) {
                              setState(() => _isSaving = false);
                            }
                          }
                        },
                  child: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar cambios'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deletePet(Map<String, dynamic> pet) async {
    final id = pet['id']?.toString() ?? '';
    final name = pet['name']?.toString() ?? 'esta mascota';

    if (id.isEmpty) {
      _showMessage('No se encontró el identificador de la mascota.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar mascota'),
        content: Text(
          '¿Estás seguro de que deseas eliminar a $name? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _petsService.deletePet(id);

      if (!mounted) return;

      await _loadPets();

      if (!mounted) return;
      _showMessage('$name fue eliminado.');
    } catch (error) {
      if (!mounted) return;

      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Widget _buildPetCard(Map<String, dynamic> pet) {
    final image = pet['photoUrl']?.toString() ?? '';

    return Container(
      height: 148,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.grayGreen),
        borderRadius: BorderRadius.circular(17),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          SizedBox(
            width: 121,
            height: double.infinity,
            child: image.isNotEmpty
                ? Image.asset(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _petPlaceholder(),
                  )
                : _petPlaceholder(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.pets,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _displayType(pet['type']?.toString()),
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pet['name']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_vert,
                          color: AppColors.primary,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') {
                            _editPet(pet);
                          } else if (value == 'delete') {
                            _deletePet(pet);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Editar'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Eliminar',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    '${pet['breed'] ?? 'Sin raza'} · ${_calculateAge(pet['birthDate'])}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Container(height: 1, color: AppColors.grayGreen),
                  InkWell(
                    onTap: () {
                      _showMessage(
                        'Próximamente podrás buscar cuidados para ${pet['name']}.',
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Row(
                        children: [
                          Text(
                            'Buscar cuidados',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.arrow_forward,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _petPlaceholder() {
    return Container(
      color: AppColors.softGreen,
      child: const Center(
        child: Icon(Icons.pets, size: 45, color: AppColors.primary),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final items = [
      {'icon': Icons.home_outlined, 'label': 'Inicio'},
      {'icon': Icons.favorite_border, 'label': 'Mascotas'},
      {'icon': Icons.calendar_month_outlined, 'label': 'Solicitudes'},
    ];

    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: _selectTab,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.darkGreen,
      unselectedItemColor: AppColors.grayGreen,
      selectedFontSize: 9,
      unselectedFontSize: 9,
      items: items.map((item) {
        return BottomNavigationBarItem(
          icon: Icon(item['icon'] as IconData),
          label: item['label'] as String,
        );
      }).toList(),
    );
  }

  void _selectTab(int index) {
    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ReservationScreen()),
      ).then((_) {
        if (mounted) {
          setState(() {
            _selectedIndex = 0;
          });
        }
      });

      return;
    } else if (index == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      ).then((_) {
        if (mounted) {
          setState(() {
            _selectedIndex = 0;
          });
        }
      });
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.grayGreen)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.pets, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'VeteApp.',
                    style: GoogleFonts.poppins(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.notifications_none,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.logout, color: AppColors.primary),
                  ),
                ],
              ),
            ),

            // CONTENIDO
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TU PEQUEÑA GRAN FAMILIA',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Mis mascotas',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    Text(
                      'Su mundo gira a tu alrededor. El nuestro, alrededor de ellos.',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // BOTÓN AGREGAR
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _addPet,
                        icon: const Icon(Icons.add, color: Colors.white),
                        label: Text(
                          'Agregar mascota',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.darkGreen,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // MENSAJE INFORMATIVO
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.softGreen,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.pets,
                              color: AppColors.darkGreen,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cada mascota tiene una historia única.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.darkGreen,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Guarda sus datos aquí para encontrar el cuidado perfecto cuando lo necesite.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // LISTA DE MASCOTAS
                    // LISTA DE MASCOTAS
                    if (_isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(30),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_errorMessage != null)
                      Center(
                        child: Column(
                          children: [
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: AppColors.error,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: _loadPets,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    else if (_pets.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Todavía no tienes mascotas registradas.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                    else
                      ..._pets.map(_buildPetCard),

                    // AGREGAR OTRA MASCOTA
                    InkWell(
                      onTap: _addPet,
                      borderRadius: BorderRadius.circular(17),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.softGreen,
                          border: Border.all(
                            color: AppColors.grayGreen,
                            style: BorderStyle.solid,
                          ),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.lightGreen,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '¿Hay alguien más en la familia?',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.darkGreen,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Agrega otra mascota a tu perfil',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }
}
